import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../models/app_settings.dart';
import '../models/backend_contract.dart';
import 'backend_locator.dart';

class BackendRunner {
  BackendRunner({BackendLocator? locator}) : _locator = locator ?? BackendLocator();

  final BackendLocator _locator;

  Future<BatchReport> runBatch({
    required String inputFolder,
    required AppSettings settings,
    void Function(BackendProgressEvent event)? onEvent,
  }) async {
    final plans = await _locator.resolvePlans();
    Object? lastError;

    for (final plan in plans) {
      try {
        return await _runWithPlan(
          plan: plan,
          inputFolder: inputFolder,
          settings: settings,
          onEvent: onEvent,
        );
      } on ProcessException catch (error) {
        lastError = error;
      } on FileSystemException catch (error) {
        lastError = error;
      }
    }

    throw Exception(
      'The app could not start the local extraction engine. ${lastError ?? ''}'.trim(),
    );
  }

  Future<BatchReport> _runWithPlan({
    required BackendLaunchPlan plan,
    required String inputFolder,
    required AppSettings settings,
    void Function(BackendProgressEvent event)? onEvent,
  }) async {
    final args = [
      ...plan.argumentsPrefix,
      '--input-folder',
      inputFolder,
      '--output-root',
      settings.outputRoot,
      '--ocr-language',
      settings.ocrLanguage,
      if (settings.templateProfile.trim().isNotEmpty) ...[
        '--template-profile',
        settings.templateProfile.trim(),
      ],
      if (settings.generateCsv) '--generate-csv',
      if (plan.tesseractCmd != null) ...['--tesseract-cmd', plan.tesseractCmd!],
    ];

    final process = await Process.start(
      plan.executable,
      args,
      workingDirectory: plan.backendRoot,
      runInShell: Platform.isWindows,
    );

    final completer = Completer<BatchReport>();
    final stderrBuffer = StringBuffer();

    process.stderr
        .transform(utf8.decoder)
        .listen(stderrBuffer.write, onDone: () {}, onError: (_) {});

    process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
      if (line.trim().isEmpty) {
        return;
      }

      final payload = jsonDecode(line) as Map<String, dynamic>;
      final eventName = payload['event'] as String? ?? '';
      switch (eventName) {
        case 'run_started':
          onEvent?.call(
            BackendProgressEvent(
              type: BackendEventType.runStarted,
              totalFiles: payload['totalFiles'] as int? ?? 0,
              processedFiles: payload['processedFiles'] as int? ?? 0,
            ),
          );
          break;
        case 'file_started':
          onEvent?.call(
            BackendProgressEvent(
              type: BackendEventType.fileStarted,
              fileName: payload['fileName'] as String? ?? '',
              totalFiles: payload['totalFiles'] as int? ?? 0,
              index: payload['index'] as int? ?? 0,
            ),
          );
          break;
        case 'file_finished':
          onEvent?.call(
            BackendProgressEvent(
              type: BackendEventType.fileFinished,
              fileName: payload['fileName'] as String? ?? '',
              status: payload['status'] as String? ?? '',
              processedFiles: payload['processedFiles'] as int? ?? 0,
              totalFiles: payload['totalFiles'] as int? ?? 0,
              index: payload['index'] as int? ?? 0,
            ),
          );
          break;
        case 'run_finished':
          final report = BatchReport.fromMap(payload['report'] as Map<String, dynamic>);
          onEvent?.call(
            BackendProgressEvent(type: BackendEventType.runFinished, report: report),
          );
          if (!completer.isCompleted) {
            completer.complete(report);
          }
          break;
        case 'run_error':
          final message = payload['message'] as String? ?? 'Processing failed.';
          onEvent?.call(
            BackendProgressEvent(type: BackendEventType.runError, message: message),
          );
          if (!completer.isCompleted) {
            completer.completeError(Exception(message));
          }
          break;
      }
    });

    final exitCode = await process.exitCode;
    if (!completer.isCompleted && exitCode != 0) {
      throw ProcessException(
        plan.executable,
        args,
        stderrBuffer.toString().trim().isEmpty
            ? 'The local extraction engine exited with code $exitCode.'
            : stderrBuffer.toString().trim(),
        exitCode,
      );
    }

    final report = await completer.future;
    if (p.normalize(report.outputFolder).isEmpty) {
      throw const FormatException('The backend returned an incomplete report.');
    }
    return report;
  }
}
