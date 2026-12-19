import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { logger } from "firebase-functions";
import { onRequest } from "firebase-functions/https";
import { onSchedule } from "firebase-functions/scheduler";

initializeApp();

class ServerError extends Error {
  constructor(type, statusCode, message = "Server error") {
    super(message);
    this.name = this.constructor.name;
    this.type = type;
    this.statusCode = statusCode;
  }
}

export const playground = onRequest(async (req, res) => {
  const servers = await getFreshCloudflareIceServers();
  logger.log("Playground started", servers);

  const connectionConfig = {
    date: new Date().toISOString(),
    iceServers: JSON.stringify(servers),
    provider: `cloudflare`,
  };
  await getFirestore().doc("appInfo/appInfo").update({ connectionConfig });
  logger.log("Updated connection config", { connectionConfig });

  res.send("Hello CF!");
});

async function getFreshCloudflareIceServers() {
  const cloudflareId = process.env.CLOUDFLARE_TURN_KEY_ID;
  const cloudflareToken = process.env.CLOUDFLARE_TURN_KEY_API_TOKEN;

  if (!cloudflareToken || !cloudflareId) {
    throw new Error("Missing Cloudflare credentials");
  }

  const url = `https://rtc.live.cloudflare.com/v1/turn/keys/${cloudflareId}/credentials/generate`;
  const response = await fetch(url, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${cloudflareToken}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ ttl: 86400 }),
  });
  if (!response.ok) {
    console.log("Failed request", response.status, response.statusText);
    const error = await response.text();
    console.log("Cloudflare error", error);
    throw new Error("Cloudflare request failed");
  }
  const data = await response.json();
  logger.log("Cloudflare response", data);

  // Cloudflare only returns one server
  const iceServer = data.iceServers;
  return [iceServer];
}

export const updateIceServers = onSchedule("every 6 hours", async () => {
  const iceServers = await getFreshCloudflareIceServers();
  const connectionConfig = {
    date: new Date().toISOString(),
    iceServers: JSON.stringify(iceServers),
    provider: `cloudflare`,
  };
  await getFirestore().doc("appInfo/appInfo").update({ connectionConfig });
  logger.log("Updated connection config", { connectionConfig });
});

// Requests are held open while waiting for the other device (see
// pairingFunction), so the function timeout must stay above that wait.
export const pairing = onRequest({ timeoutSeconds: 60 }, async (req, res) => {
  try {
    let result = await pairingFunction(req.body);
    res.send(result);
  } catch (error) {
    logger.error(error);
    res.status(error?.statusCode || 500).send({
      error: error?.type || error?.message || "unknown",
    });
  }
});

async function pairingFunction(body) {
  let { localCode, remoteCode, deviceKey, deviceName, devicePlatform, meta } =
    body;

  if (meta?.deviceName) deviceName = meta.deviceName;
  if (meta?.devicePlatform) devicePlatform = meta.devicePlatform;

  logger.log("Pairing started", { body });

  if (!localCode || !remoteCode || !deviceKey) {
    throw new ServerError("invalidParams", 400);
  }

  const localConnection = {
    date: new Date(),
    deviceName,
    localCode,
    remoteCode,
    deviceKey,
    devicePlatform: devicePlatform || null,
    meta: meta || {},
  };
  const localConnectionRef = await getFirestore()
    .collection("connections")
    .add(localConnection);
  logger.log("Added local connection", localConnection);

  const remoteConnection = await new Promise((resolve, reject) => {
    let unsubscribe;
    // Must stay below the function timeout (60s), otherwise the
    // client gets a 408 "upstream request timeout" instead of this error.
    const timerId = setTimeout(() => {
      unsubscribe();
      // Remove our candidate so a later attempt with the same codes does not
      // match this stale one.
      localConnectionRef.delete().catch((error) => {
        logger.error("Could not delete timed out connection", error);
      });
      reject(
        new ServerError(
          "timeout",
          400,
          "Pairing timed out. Verify you entered the correct pairing codes on both devices."
        )
      );
    }, 50 * 1000);

    async function handleConnectionSnapshot(snapshot) {
      for (const change of snapshot.docChanges()) {
        if (change.type === "added") {
          const data = change.doc.data();
          logger.log("New pair candidate", data);
          await change.doc.ref.delete();
          if (data.localCode === remoteCode) {
            clearTimeout(timerId);
            unsubscribe();
            resolve(data);
          } else {
            logger.error("Invalid pairing code found");
          }
        }
      }
    }

    unsubscribe = getFirestore()
      .collection("connections")
      .where("remoteCode", "==", localCode)
      .onSnapshot(
        async (snapshot) => {
          try {
            await handleConnectionSnapshot(snapshot);
          } catch (error) {
            logger.log("Could not handle pairing connections", error);
            reject(error);
          }
        },
        (error) => {
          logger.log(
            "Could not listen for pairing connections",
            error
          );
          reject(error);
        }
      );
  });

  const response = {
    deviceKey: remoteConnection.deviceKey,
    deviceName: remoteConnection.deviceName, // Deprecated
    devicePlatform: remoteConnection.devicePlatform, // Deprecated
    meta: remoteConnection.meta || {},
  };

  logger.log("Pairing succeeded", response);

  return response;
}
