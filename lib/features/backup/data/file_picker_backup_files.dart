import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import '../domain/backup_repository.dart';

/// Far above any real backup: 10,000 entries take a few megabytes.
const _maxBytes = 50 * 1024 * 1024;

class FilePickerBackupFiles implements BackupFiles {
  @override
  Future<bool> save(
    String fileName,
    String contents, {
    required String mimeType,
  }) async =>
      await FilePicker.saveFile(
        fileName: fileName,
        bytes: utf8.encode(contents),
        mimeType: mimeType,
      ) !=
      null;

  @override
  Future<String?> pick() async {
    // Any type: Android does not reliably filter for .json files.
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    try {
      if ((await file.length() ?? 0) > _maxBytes) {
        throw const FormatException('This file is too large to be a backup.');
      }
      final bytes = await file.readAsBytes();
      try {
        return utf8.decode(bytes);
      } on FormatException {
        throw const FormatException(
          'This file is not an Expense Tracker backup.',
        );
      }
    } finally {
      // The picker leaves a readable copy of the data in the app's cache.
      await FilePicker.clearTemporaryFiles();
    }
  }
}
