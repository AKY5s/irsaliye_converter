import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/app_shell.dart';
import '../features/home/home_screen.dart';
import '../features/processing/processing_screen.dart';
import '../features/results/results_screen.dart';
import '../features/settings/settings_screen.dart';
import 'app_controller.dart';

class IrsaliyeApp extends StatefulWidget {
  const IrsaliyeApp({super.key});

  @override
  State<IrsaliyeApp> createState() => _IrsaliyeAppState();
}

class _IrsaliyeAppState extends State<IrsaliyeApp> {
  final AppController _controller = AppController();

  @override
  void initState() {
    super.initState();
    _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Irsaliye Converter',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          home: AppShell(
            selectedIndex: _controller.selectedTab.index,
            onDestinationSelected: (index) => _controller.selectTab(AppTab.values[index]),
            title: _titleForTab(_controller.selectedTab),
            subtitle: _subtitleForTab(_controller.selectedTab),
            child: _buildScreen(),
          ),
        );
      },
    );
  }

  Widget _buildScreen() {
    switch (_controller.selectedTab) {
      case AppTab.home:
        return HomeScreen(
          inputFolder: _controller.inputFolder,
          pdfCount: _controller.pdfCount,
          errorMessage: _controller.errorMessage,
          isBusy: _controller.isBusy,
          onPickFolder: _controller.selectInputFolder,
          onProcess: _controller.startProcessing,
          onOpenSettings: () => _controller.selectTab(AppTab.settings),
          onFolderDropped: _controller.setInputFolder,
        );
      case AppTab.processing:
        return ProcessingScreen(
          totalFiles: _controller.totalFiles,
          processedFiles: _controller.processedFiles,
          currentFile: _controller.currentFile,
          successCount: _controller.successCount,
          partialCount: _controller.partialCount,
          failedCount: _controller.failedCount,
          isBusy: _controller.isBusy,
        );
      case AppTab.results:
        return ResultsScreen(
          report: _controller.report,
          onOpenOutputFolder: _controller.openOutputFolder,
        );
      case AppTab.settings:
        return SettingsScreen(
          settings: _controller.settings,
          onSave: _controller.updateSettings,
          onPickOutputFolder: _controller.pickOutputFolder,
        );
    }
  }

  String _titleForTab(AppTab tab) {
    switch (tab) {
      case AppTab.home:
        return 'Folder in. Clean data out.';
      case AppTab.processing:
        return 'Processing your delivery notes';
      case AppTab.results:
        return 'Results ready';
      case AppTab.settings:
        return 'Simple settings for local runs';
    }
  }

  String _subtitleForTab(AppTab tab) {
    switch (tab) {
      case AppTab.home:
        return 'Choose or drop a folder of irsaliye PDFs, then start one clean batch run.';
      case AppTab.processing:
        return 'Watch the current file, progress, and result counts without seeing backend noise.';
      case AppTab.results:
        return 'Review the finished batch, open the output folder, and inspect any files that need a quick check.';
      case AppTab.settings:
        return 'Set your output folder, reading language, optional CSV export, and default profile.';
    }
  }
}
