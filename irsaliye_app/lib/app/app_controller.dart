import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/models/app_settings.dart';
import '../core/models/backend_contract.dart';
import '../core/services/backend_runner.dart';
import '../core/services/folder_service.dart';
import '../core/services/settings_store.dart';
import '../core/services/system_actions.dart';

enum AppTab { home, processing, results, settings }

class AppController extends ChangeNotifier {
  AppController({
    SettingsStore? settingsStore,
    FolderService? folderService,
    BackendRunner? backendRunner,
    SystemActions? systemActions,
  })  : _settingsStore = settingsStore ?? SettingsStore(),
        _folderService = folderService ?? FolderService(),
        _backendRunner = backendRunner ?? BackendRunner(),
        _systemActions = systemActions ?? SystemActions();

  final SettingsStore _settingsStore;
  final FolderService _folderService;
  final BackendRunner _backendRunner;
  final SystemActions _systemActions;

  AppTab selectedTab = AppTab.home;
  AppSettings? settings;
  String inputFolder = '';
  int pdfCount = 0;
  bool isBusy = false;
  String currentFile = '';
  int totalFiles = 0;
  int processedFiles = 0;
  int successCount = 0;
  int partialCount = 0;
  int failedCount = 0;
  String? errorMessage;
  BatchReport? report;

  Future<void> initialize() async {
    settings = await _settingsStore.load();
    notifyListeners();
  }

  Future<void> selectInputFolder() async {
    final picked = await _folderService.pickFolder(
      initialDirectory: inputFolder.isNotEmpty ? inputFolder : settings?.outputRoot,
    );
    if (picked == null || picked.isEmpty) {
      return;
    }
    await setInputFolder(picked);
  }

  Future<void> setInputFolder(String folder) async {
    inputFolder = folder;
    pdfCount = await _folderService.countPdfFiles(folder);
    errorMessage = null;
    notifyListeners();
  }

  Future<void> pickOutputFolder() async {
    final picked = await _folderService.pickFolder(
      initialDirectory: settings?.outputRoot,
    );
    if (picked == null || settings == null) {
      return;
    }
    settings = settings!.copyWith(outputRoot: picked);
    await _settingsStore.save(settings!);
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings nextSettings) async {
    settings = nextSettings;
    await _settingsStore.save(nextSettings);
    notifyListeners();
  }

  void selectTab(AppTab tab) {
    selectedTab = tab;
    notifyListeners();
  }

  Future<void> startProcessing() async {
    final currentSettings = settings;
    if (currentSettings == null) {
      return;
    }
    if (inputFolder.trim().isEmpty || pdfCount == 0) {
      errorMessage = 'Choose a folder that contains PDF files before processing.';
      notifyListeners();
      return;
    }

    isBusy = true;
    errorMessage = null;
    report = null;
    currentFile = '';
    totalFiles = 0;
    processedFiles = 0;
    successCount = 0;
    partialCount = 0;
    failedCount = 0;
    selectedTab = AppTab.processing;
    notifyListeners();

    try {
      final finishedReport = await _backendRunner.runBatch(
        inputFolder: inputFolder,
        settings: currentSettings,
        onEvent: _handleProgressEvent,
      );
      report = finishedReport;
      totalFiles = finishedReport.summary.totalFiles;
      processedFiles = finishedReport.summary.processedFiles;
      successCount = finishedReport.summary.successCount;
      partialCount = finishedReport.summary.partialCount;
      failedCount = finishedReport.summary.failedCount;
      selectedTab = AppTab.results;
      if (currentSettings.autoOpenOutput) {
        unawaited(_systemActions.openFolder(finishedReport.outputFolder));
      }
    } catch (error) {
      errorMessage = '$error';
      selectedTab = AppTab.home;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> openOutputFolder() async {
    if (report == null) {
      return;
    }
    await _systemActions.openFolder(report!.outputFolder);
  }

  void _handleProgressEvent(BackendProgressEvent event) {
    switch (event.type) {
      case BackendEventType.runStarted:
        totalFiles = event.totalFiles ?? totalFiles;
        processedFiles = event.processedFiles ?? processedFiles;
        break;
      case BackendEventType.fileStarted:
        currentFile = event.fileName ?? '';
        totalFiles = event.totalFiles ?? totalFiles;
        break;
      case BackendEventType.fileFinished:
        processedFiles = event.processedFiles ?? processedFiles;
        currentFile = event.fileName ?? currentFile;
        switch (event.status) {
          case 'success':
            successCount += 1;
            break;
          case 'partial':
            partialCount += 1;
            break;
          case 'failed':
            failedCount += 1;
            break;
          default:
            break;
        }
        break;
      case BackendEventType.runFinished:
        if (event.report != null) {
          report = event.report;
        }
        break;
      case BackendEventType.runError:
        errorMessage = event.message;
        break;
    }
    notifyListeners();
  }
}
