import 'package:flutter/material.dart';

import '../../core/models/backend_contract.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({
    super.key,
    required this.report,
    required this.onOpenOutputFolder,
  });

  final BatchReport? report;
  final Future<void> Function() onOpenOutputFolder;

  @override
  Widget build(BuildContext context) {
    if (report == null) {
      return const Center(
        child: Text(
          'Run a folder first to see results here.',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      );
    }

    final currentReport = report!;
    return ListView(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Batch complete',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Your files were processed locally. The export files below are ready to open.',
                  style: TextStyle(height: 1.5),
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    _SummaryCard(title: 'Total', value: '${currentReport.summary.totalFiles}', tone: const Color(0xFFEDE1BF)),
                    _SummaryCard(title: 'Successful', value: '${currentReport.summary.successCount}', tone: const Color(0xFFD7EADB)),
                    _SummaryCard(title: 'Needs review', value: '${currentReport.summary.partialCount}', tone: const Color(0xFFF4E0AE)),
                    _SummaryCard(title: 'Failed', value: '${currentReport.summary.failedCount}', tone: const Color(0xFFF3D5CE)),
                  ],
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.icon(
                      onPressed: onOpenOutputFolder,
                      icon: const Icon(Icons.folder_open),
                      label: const Text('Open output folder'),
                    ),
                    Chip(label: Text(currentReport.artifacts.excelPath)),
                  ],
                ),
                const SizedBox(height: 20),
                _ArtifactTile(label: 'Excel output', path: currentReport.artifacts.excelPath),
                _ArtifactTile(label: 'Review file', path: currentReport.artifacts.reviewPath),
                if ((currentReport.artifacts.csvPath ?? '').isNotEmpty)
                  _ArtifactTile(label: 'CSV output', path: currentReport.artifacts.csvPath!),
                _ArtifactTile(label: 'Processing log', path: currentReport.artifacts.logPath),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        ...currentReport.documents.map(
          (document) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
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
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                        ),
                        _StatusBadge(label: document.statusLabel),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(document.summaryText, style: const TextStyle(height: 1.5)),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _ValueTile(label: 'Receiver', value: _showValue(document.receiverName)),
                        _ValueTile(label: 'Address', value: _showValue(document.receiverAddress)),
                        _ValueTile(label: 'Phone', value: _showValue(document.receiverPhone)),
                        _ValueTile(label: 'Confidence', value: document.confidenceLabel),
                        _ValueTile(label: 'Method', value: document.methodLabel),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFBF7EF),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        document.nextStep,
                        style: const TextStyle(fontWeight: FontWeight.w700, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _showValue(String value) {
    return value.trim().isEmpty ? 'Not found' : value;
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.tone,
  });

  final String title;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: tone, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _ArtifactTile extends StatelessWidget {
  const _ArtifactTile({required this.label, required this.path});

  final String label;
  final String path;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFCF6),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE6DDCD)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(path, style: const TextStyle(height: 1.4)),
          ],
        ),
      ),
    );
  }
}

class _ValueTile extends StatelessWidget {
  const _ValueTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 180, maxWidth: 320),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6DDCD)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF59655E))),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(height: 1.4)),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    Color color = const Color(0xFFF3D5CE);
    if (label == 'Ready to use') {
      color = const Color(0xFFD7EADB);
    } else if (label == 'Needs a quick check') {
      color = const Color(0xFFF4E0AE);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }
}
