import 'dart:io';

class SystemActions {
  Future<void> openFolder(String folderPath) async {
    if (folderPath.isEmpty) {
      return;
    }

    if (Platform.isWindows) {
      await Process.run('explorer', [folderPath]);
      return;
    }
    if (Platform.isMacOS) {
      await Process.run('open', [folderPath]);
      return;
    }
    await Process.run('xdg-open', [folderPath]);
  }
}
