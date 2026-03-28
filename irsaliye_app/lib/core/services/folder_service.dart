import 'dart:io';

import 'package:file_selector/file_selector.dart';

class FolderService {
  Future<String?> pickFolder({String? initialDirectory}) {
    return getDirectoryPath(initialDirectory: initialDirectory);
  }

  Future<int> countPdfFiles(String folderPath) async {
    final directory = Directory(folderPath);
    if (!await directory.exists()) {
      return 0;
    }

    var count = 0;
    await for (final entity in directory.list()) {
      if (entity is File && entity.path.toLowerCase().endsWith('.pdf')) {
        count += 1;
      }
    }
    return count;
  }
}
