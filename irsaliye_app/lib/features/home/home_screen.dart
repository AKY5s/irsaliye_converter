import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.inputFolder,
    required this.pdfCount,
    required this.errorMessage,
    required this.isBusy,
    required this.onPickFolder,
    required this.onProcess,
    required this.onOpenSettings,
    required this.onFolderDropped,
  });

  final String inputFolder;
  final int pdfCount;
  final String? errorMessage;
  final bool isBusy;
  final Future<void> Function() onPickFolder;
  final Future<void> Function() onProcess;
  final VoidCallback onOpenSettings;
  final Future<void> Function(String path) onFolderDropped;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        DropTarget(
          onDragDone: (details) async {
            final first = details.files.isEmpty ? null : details.files.first;
            if (first == null) {
              return;
            }
            final entity = FileSystemEntity.typeSync(first.path);
            if (entity == FileSystemEntityType.directory) {
              await onFolderDropped(first.path);
            }
          },
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: isBusy ? null : onPickFolder,
                        icon: const Icon(Icons.folder_open),
                        label: const Text('Choose folder'),
                      ),
                      OutlinedButton.icon(
                        onPressed: isBusy ? null : onOpenSettings,
                        icon: const Icon(Icons.tune),
                        label: const Text('Settings'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBF7EF),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFE5D9C7)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Drop a folder here or choose one manually.',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'The app will scan the folder, count the supported PDF files, and prepare a single batch run.',
                          style: TextStyle(height: 1.5),
                        ),
                        const SizedBox(height: 18),
                        _InfoRow(
                          label: 'Selected folder',
                          value: inputFolder.isEmpty ? 'No folder selected yet.' : inputFolder,
                        ),
                        const SizedBox(height: 12),
                        _InfoRow(
                          label: 'Supported files',
                          value: pdfCount == 0 ? 'No PDF files found yet.' : '$pdfCount PDF file(s) ready',
                        ),
                      ],
                    ),
                  ),
                  if (errorMessage != null) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCE5E1),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        errorMessage!,
                        style: const TextStyle(color: Color(0xFF842D1F), height: 1.4),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    onPressed: isBusy || pdfCount == 0 ? null : onProcess,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(isBusy ? 'Processing...' : 'Process folder'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF5F665E)),
        ),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontSize: 15, height: 1.4)),
      ],
    );
  }
}
