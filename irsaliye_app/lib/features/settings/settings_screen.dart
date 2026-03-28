import 'package:flutter/material.dart';

import '../../core/models/app_settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onSave,
    required this.onPickOutputFolder,
  });

  final AppSettings? settings;
  final ValueChanged<AppSettings> onSave;
  final Future<void> Function() onPickOutputFolder;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _outputController;
  late final TextEditingController _ocrLanguageController;
  late final TextEditingController _profileController;
  bool _generateCsv = false;
  bool _autoOpenOutput = true;

  @override
  void initState() {
    super.initState();
    _outputController = TextEditingController(text: widget.settings?.outputRoot ?? '');
    _ocrLanguageController = TextEditingController(text: widget.settings?.ocrLanguage ?? 'tur+eng');
    _profileController = TextEditingController(text: widget.settings?.templateProfile ?? '');
    _generateCsv = widget.settings?.generateCsv ?? false;
    _autoOpenOutput = widget.settings?.autoOpenOutput ?? true;
  }

  @override
  void didUpdateWidget(covariant SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.settings != oldWidget.settings && widget.settings != null) {
      _outputController.text = widget.settings!.outputRoot;
      _ocrLanguageController.text = widget.settings!.ocrLanguage;
      _profileController.text = widget.settings!.templateProfile;
      _generateCsv = widget.settings!.generateCsv;
      _autoOpenOutput = widget.settings!.autoOpenOutput;
    }
  }

  @override
  void dispose() {
    _outputController.dispose();
    _ocrLanguageController.dispose();
    _profileController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Settings',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Keep this screen simple. These options shape where files go and how the local extraction run behaves.',
                  style: TextStyle(height: 1.5),
                ),
                const SizedBox(height: 22),
                TextField(
                  controller: _outputController,
                  decoration: const InputDecoration(
                    labelText: 'Output folder',
                    hintText: 'Choose where export files should be saved',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    await widget.onPickOutputFolder();
                    if (widget.settings != null) {
                      _outputController.text = widget.settings!.outputRoot;
                    }
                  },
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Choose output folder'),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _ocrLanguageController,
                  decoration: const InputDecoration(
                    labelText: 'Reading language',
                    hintText: 'Example: tur+eng',
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _profileController,
                  decoration: const InputDecoration(
                    labelText: 'Template profile',
                    hintText: 'Leave blank to use the default profile',
                  ),
                ),
                const SizedBox(height: 18),
                SwitchListTile.adaptive(
                  value: _generateCsv,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Also create CSV output'),
                  subtitle: const Text('Excel stays primary. Turn this on only if you also want CSV files.'),
                  onChanged: (value) => setState(() => _generateCsv = value),
                ),
                SwitchListTile.adaptive(
                  value: _autoOpenOutput,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Open the output folder after each run'),
                  subtitle: const Text('Helpful when you want to jump straight to the finished files.'),
                  onChanged: (value) => setState(() => _autoOpenOutput = value),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Save settings'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _save() {
    widget.onSave(
      AppSettings(
        outputRoot: _outputController.text.trim(),
        ocrLanguage: _ocrLanguageController.text.trim().isEmpty
            ? 'tur+eng'
            : _ocrLanguageController.text.trim(),
        templateProfile: _profileController.text.trim(),
        generateCsv: _generateCsv,
        autoOpenOutput: _autoOpenOutput,
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Settings saved')),
    );
  }
}
