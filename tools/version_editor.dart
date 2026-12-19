import 'dart:io';

import 'command_runner.dart';
import 'tools_config.dart';

class VersionEditor {
  List<int> bumpPatchVersion({bool shouldCommit = true}) {
    var pubspecFile = File(Config.localPubspecPath);
    var snapcraftFile = File(Config.localSnapcraftPath);
    var oldVersion = readCurrentVersion();
    var oldBuild = readCurrentBuildNumber();
    var newVersion = [oldVersion[0], oldVersion[1], oldVersion[2] + 1];
    // The build number must keep increasing across all versions (Google Play
    // rejects lower version codes), so it is bumped separately from the patch.
    var newBuild = oldBuild + 1;

    _replaceLine(snapcraftFile, "version: \"${oldVersion.join('.')}\"",
        "version: \"${newVersion.join('.')}\"");
    _replaceLine(
        pubspecFile,
        'version: ${oldVersion.join('.')}+$oldBuild',
        'version: ${newVersion.join('.')}+$newBuild');

    if (shouldCommit) {
      runLocalCommand('git reset');
      runLocalCommand('git add ${pubspecFile.path} ${snapcraftFile.path}');
      runLocalCommand('git commit -m v${newVersion.join('.')}');
      runLocalCommand('git tag v${newVersion.join('.')} -f');
      runLocalCommand('git push && git push -f --tags');
    }

    print(newVersion.join('.'));

    return newVersion;
  }

  List<int> readCurrentVersion() {
    var pubspecFile = File(Config.localPubspecPath);
    var content = pubspecFile.readAsStringSync();
    var lines = content.split('\n');
    var index = lines.indexWhere((element) => element.startsWith('version:'));
    String versionLine = lines[index];
    var versionPart =
        versionLine.substring('version: '.length, versionLine.indexOf('+'));
    var parts = versionPart.split('.').map((it) => int.parse(it));
    return parts.toList();
  }

  int readCurrentBuildNumber() {
    var content = File(Config.localPubspecPath).readAsStringSync();
    var versionLine =
        content.split('\n').firstWhere((line) => line.startsWith('version:'));
    return int.parse(versionLine.substring(versionLine.indexOf('+') + 1).trim());
  }

  void _replaceLine(File file, Pattern lineMatch, String newLine) {
    var runnerFileContents = file.readAsStringSync();
    var lines = runnerFileContents.split('\n');
    var indexes = lines.where((element) => element.startsWith(lineMatch));
    if (indexes.length != 1) {
      throw Exception(
          'Not matching 1 line. Matches: ${indexes.length} Wanted: $lineMatch File: ${file.path}');
    }
    var index = lines.indexWhere((element) => element.startsWith(lineMatch));
    lines[index] = newLine;
    file.writeAsStringSync(lines.join('\n'));
  }
}
