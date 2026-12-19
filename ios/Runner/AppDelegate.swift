import UIKit
import Flutter
import QuickLook

@main
@objc class AppDelegate: FlutterAppDelegate {
    
    var pendingFileUrls = [String]()
    var pendingErrorType: String?
    var pendingErrorMessage: String?
    var eventSink: FlutterEventSink?
    var eventChannel: FlutterEventChannel!
    
    var methodChannel: FlutterMethodChannel!
    var backgroundTaskIdentifier: UIBackgroundTaskIdentifier? = nil
    
    private var sceneWindow: UIWindow? {
        return (UIApplication.shared.connectedScenes.first?.delegate as? SceneDelegate)?.window
    }

    // Called by SceneDelegate once the FlutterViewController has been created.
    func setUpFlutter(_ flutterViewController: FlutterViewController) {
        GeneratedPluginRegistrant.register(with: flutterViewController.engine)

        let messenger = flutterViewController.binaryMessenger
        methodChannel = FlutterMethodChannel(name: "io.flown.airdash/communicator", binaryMessenger: messenger)
        eventChannel = FlutterEventChannel(name: "io.flown.airdash/event_communicator", binaryMessenger: messenger)
        eventChannel.setStreamHandler(self)

        methodChannel.setMethodCallHandler { [weak self] call, result in
            guard let self = self else { return }
            if call.method == "startFileSending" {
                self.backgroundTaskIdentifier = UIApplication.shared.beginBackgroundTask()
                result(true)
            } else if call.method == "endFileSending" {
                if let identifier = self.backgroundTaskIdentifier {
                    UIApplication.shared.endBackgroundTask(identifier)
                    self.backgroundTaskIdentifier = nil
                }
                result(true)
            } else if call.method == "openFile" {
                if let args = call.arguments as? [String: Any], let urls = args["urls"] as? [String],
                   let rootViewController = self.sceneWindow?.rootViewController {
                    self.openRawUrls(urls, rootViewController, result)
                } else {
                    result(FlutterError(code: "BAD_ARGS", message: "Wrong argument type", details: nil))
                }
            } else {
                result(FlutterMethodNotImplemented)
            }
        }
    }

    // Returns true if the url was a share extension url and was handled.
    @discardableResult
    func handleIncomingUrl(_ url: URL) -> Bool {
        if hasMatchingSchemePrefix(url) {
            handleUrls()
            return true
        }
        return false
    }

    private func openRawUrls(_ rawUrls: [String], _ vc: UIViewController, _ result: @escaping FlutterResult) {
        var urls = [URL]()
        for rawUrl in rawUrls {
            let url = URL(string: "file://\(rawUrl)")
            if let url = url {
                urls.append(url)
            } else {
                result(FlutterError(code: "BAD_ARGS", message: "Invalid URL", details: nil))
                break
            }
        }
        let quickLookVC = QuickLookViewController(urls)
        vc.present(quickLookVC, animated: true)
        result(true)
    }
}

extension AppDelegate: FlutterStreamHandler {
    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        notifyAboutFiles()
        print("Started event sink listener")
        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        eventSink = nil
        return nil
    }
    
    func handleUrls() {
        let store = UserDefaults(suiteName: getGroupId())!
        
        if let urls = store.object(forKey: "files") as? [String] {
            pendingFileUrls.append(contentsOf: urls)
            notifyAboutFiles()
        } else {
            pendingErrorType = store.object(forKey: "errorType") as? String ?? "unknownError"
            pendingErrorMessage = store.object(forKey: "errorMessage") as? String ?? "Unknown error"
            notifyAboutFiles()
        }
        store.removeObject(forKey: "files")
        store.removeObject(forKey: "errorType")
        store.removeObject(forKey: "errorMessage")
    }
    
    private func getGroupId() -> String {
        return "group.io.flown.airdashn.appgroup"
    }
    
    public func hasMatchingSchemePrefix(_ url: URL) -> Bool {
        if let bundleId = Bundle.main.bundleIdentifier {
            return url.absoluteString.hasPrefix("ShareMedia-\(bundleId)")
        }
        return false
    }
    
    private func notifyAboutFiles() {
        guard let eventSink = eventSink else { return }
        
        if !pendingFileUrls.isEmpty {
            eventSink(pendingFileUrls)
            pendingFileUrls.removeAll()
        } else if let type = pendingErrorType {
            let message = pendingErrorMessage ?? "Unknown message"
            eventSink(FlutterError(code: type, message: message, details: nil))
            pendingErrorType = nil
            pendingErrorMessage = nil
        }
    }
}

class QuickLookViewController: UIViewController, QLPreviewControllerDataSource {
    
    var urlsOfResources: [URL]
    var shownResource: Bool = false
    
    init(_ resourceURLs: [URL]) {
        self.urlsOfResources = resourceURLs
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidAppear(_ animated: Bool) {
        if !shownResource {
            let previewController = QLPreviewController()
            previewController.dataSource = self
            present(previewController, animated: true)
            shownResource = true
        } else {
            self.dismiss(animated: true)
        }
    }
    
    func numberOfPreviewItems(in controller: QLPreviewController) -> Int {
        return self.urlsOfResources.count
    }
    
    func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
        let url = self.urlsOfResources[index]
        return url as QLPreviewItem
    }
}

class SceneDelegate: UIResponder, UIWindowSceneDelegate, FlutterSceneLifeCycleProvider {

    var window: UIWindow?
    let sceneLifeCycleDelegate = FlutterPluginSceneLifeCycleDelegate()

    private var appDelegate: AppDelegate {
        return UIApplication.shared.delegate as! AppDelegate
    }

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let flutterViewController = FlutterViewController()
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = flutterViewController
        self.window = window
        window.makeKeyAndVisible()

        appDelegate.setUpFlutter(flutterViewController)
        sceneLifeCycleDelegate.scene(scene, willConnectTo: session, options: connectionOptions)

        for context in connectionOptions.urlContexts {
            appDelegate.handleIncomingUrl(context.url)
        }
        for userActivity in connectionOptions.userActivities {
            if let url = userActivity.webpageURL {
                appDelegate.handleIncomingUrl(url)
            }
        }
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        var unhandled = Set<UIOpenURLContext>()
        for context in URLContexts {
            if !appDelegate.handleIncomingUrl(context.url) {
                unhandled.insert(context)
            }
        }
        if !unhandled.isEmpty {
            sceneLifeCycleDelegate.scene(scene, openURLContexts: unhandled)
        }
    }

    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        if let url = userActivity.webpageURL, appDelegate.handleIncomingUrl(url) {
            return
        }
        sceneLifeCycleDelegate.scene(scene, continue: userActivity)
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        sceneLifeCycleDelegate.sceneDidDisconnect(scene)
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        sceneLifeCycleDelegate.sceneWillEnterForeground(scene)
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        sceneLifeCycleDelegate.sceneDidBecomeActive(scene)
    }

    func sceneWillResignActive(_ scene: UIScene) {
        sceneLifeCycleDelegate.sceneWillResignActive(scene)
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        print("Entered background \(UIApplication.shared.backgroundTimeRemaining)")
        sceneLifeCycleDelegate.sceneDidEnterBackground(scene)
    }

    func windowScene(_ windowScene: UIWindowScene, performActionFor shortcutItem: UIApplicationShortcutItem, completionHandler: @escaping (Bool) -> Void) {
        sceneLifeCycleDelegate.windowScene(windowScene, performActionFor: shortcutItem, completionHandler: completionHandler)
    }
}
