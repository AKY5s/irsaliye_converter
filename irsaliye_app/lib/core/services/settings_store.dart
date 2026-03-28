import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

class SettingsStore {
  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final defaultRoot = p.join(Directory.current.path, '..', 'output');
    return AppSettings(
      outputRoot: prefs.getString('outputRoot') ?? p.normalize(defaultRoot),
      ocrLanguage: prefs.getString('ocrLanguage') ?? 'tur+eng',
      templateProfile: prefs.getString('templateProfile') ?? '',
      generateCsv: prefs.getBool('generateCsv') ?? false,
      autoOpenOutput: prefs.getBool('autoOpenOutput') ?? true,
    );
  }

  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('outputRoot', settings.outputRoot);
    await prefs.setString('ocrLanguage', settings.ocrLanguage);
    await prefs.setString('templateProfile', settings.templateProfile);
    await prefs.setBool('generateCsv', settings.generateCsv);
    await prefs.setBool('autoOpenOutput', settings.autoOpenOutput);
  }
}
