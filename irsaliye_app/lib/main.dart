import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

void main() {
  runApp(const IrsaliyeApp());
}

class IrsaliyeApp extends StatelessWidget {
  const IrsaliyeApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF0E5A4F);

    return MaterialApp(
      title: 'Irsaliye Assistant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F1E8),
        cardTheme: const CardThemeData(
          color: Colors.white,
          margin: EdgeInsets.zero,
        ),
      ),
      home: const ExtractionHomePage(),
    );
  }
}

class ExtractionHomePage extends StatefulWidget {
  const ExtractionHomePage({super.key});

  @override
  State<ExtractionHomePage> createState() => _ExtractionHomePageState();
}

class _ExtractionHomePageState extends State<ExtractionHomePage> {
  final TextEditingController _backendController = TextEditingController();
  final TextEditingController _folderController = TextEditingController();
  final TextEditingController _tesseractController = TextEditingController();

  bool _isRunning = false;
  String? _errorMessage;
  AppReport? _report;

  @override
  void initState() {
    super.initState();
    _backendController.text = Directory.fromUri(
      Directory.current.uri.resolve('../'),
    ).path;
  }

  @override
  void dispose() {
    _backendController.dispose();
    _folderController.dispose();
    _tesseractController.dispose();
    super.dispose();
  }

  Future<void> _runExtraction() async {
    final inputFolder = _folderController.text.trim();
    if (inputFolder.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter the folder that contains your PDF files.';
      });
      return;
    }

    final folder = Directory(inputFolder);
    if (!folder.existsSync()) {
      setState(() {
        _errorMessage = 'The folder path could not be found.';
      });
      return;
    }

    setState(() {
      _isRunning = true;
      _errorMessage = null;
      _report = null;
    });

    try {
      final backendRoot = Directory(_backendController.text.trim());
      if (!backendRoot.existsSync()) {
        throw FileSystemException(
          'The backend folder could not be found.',
        );
      }
      final outputDir = Directory('${backendRoot.path}\\output');
      final reportPath = File(
        '${outputDir.path}\\receiver_extraction_report.json',
      );

      final pythonCommand = await _resolvePythonCommand();
      final arguments = <String>[
        if (pythonCommand == 'py') '-3',
        '${backendRoot.path}\\main.py',
        '--input-dir',
        folder.path,
        '--output-dir',
        outputDir.path,
      ];

      final tesseractPath = _tesseractController.text.trim();
      if (tesseractPath.isNotEmpty) {
        arguments.addAll(['--tesseract-cmd', tesseractPath]);
      }

      final result = await Process.run(
        pythonCommand,
        arguments,
        workingDirectory: backendRoot.path,
      );

      if (result.exitCode != 0) {
        throw ProcessException(
          pythonCommand,
          arguments,
          '${result.stderr}'.trim().isEmpty
              ? 'The extractor exited with code ${result.exitCode}.'
              : '${result.stderr}',
          result.exitCode,
        );
      }

      if (!reportPath.existsSync()) {
        throw FileSystemException(
          'The report file was not created.',
          'receiver_extraction_report.json',
        );
      }

      final reportJson = jsonDecode(reportPath.readAsStringSync()) as Map<String, dynamic>;
      setState(() {
        _report = AppReport.fromJson(reportJson);
      });
    } catch (error) {
      setState(() {
        _errorMessage = '$error';
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<String> _resolvePythonCommand() async {
    final pyResult = await Process.run('py', ['-3', '--version']);
    if (pyResult.exitCode == 0) {
      return 'py';
    }

    final pythonResult = await Process.run('python', ['--version']);
    if (pythonResult.exitCode == 0) {
      return 'python';
    }

    throw ProcessException(
      'python',
      [],
      'Python was not found. Install Python or make it available on PATH.',
      1,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFEDE5D5), Color(0xFFF8F6F0)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  _HeroPanel(isRunning: _isRunning),
                  const SizedBox(height: 20),
                  _InputPanel(
                    backendController: _backendController,
                    folderController: _folderController,
                    tesseractController: _tesseractController,
                    isRunning: _isRunning,
                    onRun: _runExtraction,
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    _ErrorBanner(message: _errorMessage!),
                  ],
                  if (_report != null) ...[
                    const SizedBox(height: 20),
                    _SummaryPanel(summary: _report!.summary),
                    const SizedBox(height: 20),
                    ..._report!.documents.map((document) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _DocumentCard(document: document),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.isRunning});

  final bool isRunning;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF123D38),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFBFE3D2),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              isRunning ? 'Processing documents...' : 'Receiver Details Assistant',
              style: const TextStyle(
                color: Color(0xFF123D38),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Turn delivery-note PDFs into clear receiver summaries.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'This app avoids OCR jargon and raw debug output. It tells you which documents are ready to use, which ones need a quick check, and what to do next.',
            style: TextStyle(
              color: Color(0xFFDCE9E5),
              fontSize: 16,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _InputPanel extends StatelessWidget {
  const _InputPanel({
    required this.backendController,
    required this.folderController,
    required this.tesseractController,
    required this.isRunning,
    required this.onRun,
  });

  final TextEditingController backendController;
  final TextEditingController folderController;
  final TextEditingController tesseractController;
  final bool isRunning;
  final Future<void> Function() onRun;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Start a new extraction',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter the folder that contains your irsaliye PDFs. The app will run the Python extractor and then show plain-language results.',
              style: TextStyle(height: 1.5),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: backendController,
              decoration: const InputDecoration(
                labelText: 'Backend folder path',
                hintText: r'C:\Users\AKY\Desktop\PROJECTS of Prague\irsaliye_converter',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: folderController,
              decoration: const InputDecoration(
                labelText: 'PDF folder path',
                hintText: r'C:\Users\AKY\Desktop\files\irsaliye',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: tesseractController,
              decoration: const InputDecoration(
                labelText: 'Tesseract path (optional)',
                hintText: r'C:\Program Files\Tesseract-OCR\tesseract.exe',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: isRunning ? null : onRun,
              icon: isRunning
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.play_arrow_rounded),
              label: Text(isRunning ? 'Processing...' : 'Run extraction'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE7E5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5A39A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: Color(0xFF9D2F20)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFF7B2418), height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({required this.summary});

  final ReportSummary summary;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        SizedBox(
          width: 250,
          child: _MetricCard(
            title: 'Total',
            value: '${summary.totalDocuments}',
            color: const Color(0xFFEEE2C1),
          ),
        ),
        SizedBox(
          width: 250,
          child: _MetricCard(
            title: 'Ready',
            value: '${summary.readyToUse}',
            color: const Color(0xFFCFE9D8),
          ),
        ),
        SizedBox(
          width: 250,
          child: _MetricCard(
            title: 'Quick Check',
            value: '${summary.needsQuickCheck}',
            color: const Color(0xFFF4E0AE),
          ),
        ),
        SizedBox(
          width: 250,
          child: _MetricCard(
            title: 'Attention',
            value: '${summary.needsAttention}',
            color: const Color(0xFFF2C9C1),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.color,
  });

  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({required this.document});

  final ReportDocument document;

  @override
  Widget build(BuildContext context) {
    final chipColor = switch (document.statusLabel) {
      'Ready to use' => const Color(0xFFCFE9D8),
      'Needs a quick check' => const Color(0xFFF4E0AE),
      _ => const Color(0xFFF2C9C1),
    };

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    document.fileName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: chipColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    document.statusLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              document.summary,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _InfoTile(label: 'Receiver', value: document.receiverName),
                _InfoTile(label: 'Address', value: document.receiverAddress),
                _InfoTile(label: 'Phone', value: document.receiverPhone),
                _InfoTile(label: 'Confidence', value: document.confidenceLabel),
                _InfoTile(label: 'How it was read', value: document.methodLabel),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F4EC),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                'Next step: ${document.nextStep}',
                style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 180, maxWidth: 320),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF9F5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6E0D2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF5E655F),
            ),
          ),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(height: 1.4)),
        ],
      ),
    );
  }
}

class AppReport {
  AppReport({
    required this.summary,
    required this.documents,
  });

  final ReportSummary summary;
  final List<ReportDocument> documents;

  factory AppReport.fromJson(Map<String, dynamic> json) {
    return AppReport(
      summary: ReportSummary.fromJson(json['summary'] as Map<String, dynamic>),
      documents: (json['documents'] as List<dynamic>)
          .map((item) => ReportDocument.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ReportSummary {
  ReportSummary({
    required this.totalDocuments,
    required this.readyToUse,
    required this.needsQuickCheck,
    required this.needsAttention,
  });

  final int totalDocuments;
  final int readyToUse;
  final int needsQuickCheck;
  final int needsAttention;

  factory ReportSummary.fromJson(Map<String, dynamic> json) {
    return ReportSummary(
      totalDocuments: json['totalDocuments'] as int,
      readyToUse: json['readyToUse'] as int,
      needsQuickCheck: json['needsQuickCheck'] as int,
      needsAttention: json['needsAttention'] as int,
    );
  }
}

class ReportDocument {
  ReportDocument({
    required this.fileName,
    required this.receiverName,
    required this.receiverAddress,
    required this.receiverPhone,
    required this.statusLabel,
    required this.summary,
    required this.nextStep,
    required this.confidenceLabel,
    required this.methodLabel,
  });

  final String fileName;
  final String receiverName;
  final String receiverAddress;
  final String receiverPhone;
  final String statusLabel;
  final String summary;
  final String nextStep;
  final String confidenceLabel;
  final String methodLabel;

  factory ReportDocument.fromJson(Map<String, dynamic> json) {
    return ReportDocument(
      fileName: json['fileName'] as String,
      receiverName: json['receiverName'] as String,
      receiverAddress: json['receiverAddress'] as String,
      receiverPhone: json['receiverPhone'] as String,
      statusLabel: json['statusLabel'] as String,
      summary: json['summary'] as String,
      nextStep: json['nextStep'] as String,
      confidenceLabel: json['confidenceLabel'] as String,
      methodLabel: json['methodLabel'] as String,
    );
  }
}
