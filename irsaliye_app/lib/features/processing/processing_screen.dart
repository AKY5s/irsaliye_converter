import 'package:flutter/material.dart';

class ProcessingScreen extends StatelessWidget {
  const ProcessingScreen({
    super.key,
    required this.totalFiles,
    required this.processedFiles,
    required this.currentFile,
    required this.successCount,
    required this.partialCount,
    required this.failedCount,
    required this.isBusy,
  });

  final int totalFiles;
  final int processedFiles;
  final String currentFile;
  final int successCount;
  final int partialCount;
  final int failedCount;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final progress = totalFiles == 0 ? 0.0 : processedFiles / totalFiles;
    return ListView(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isBusy ? 'Processing your folder' : 'No active processing run',
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text(
                  isBusy
                      ? 'The app is reading each PDF locally and building the export files for you.'
                      : 'Start a run from the home screen to see live progress here.',
                  style: const TextStyle(height: 1.5),
                ),
                const SizedBox(height: 24),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 18,
                    value: isBusy ? progress : 0,
                    backgroundColor: const Color(0xFFE8DED0),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  totalFiles == 0
                      ? 'Waiting for a folder'
                      : '$processedFiles of $totalFiles files completed',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBF7EF),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Text(
                    currentFile.isEmpty ? 'Current file will appear here.' : currentFile,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            _MetricCard(title: 'Finished', value: '$processedFiles', tone: const Color(0xFFEDE1BF)),
            _MetricCard(title: 'Successful', value: '$successCount', tone: const Color(0xFFD7EADB)),
            _MetricCard(title: 'Needs review', value: '$partialCount', tone: const Color(0xFFF4E0AE)),
            _MetricCard(title: 'Failed', value: '$failedCount', tone: const Color(0xFFF3D5CE)),
          ],
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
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
      width: 240,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tone,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
