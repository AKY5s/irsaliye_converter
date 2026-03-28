class AppSettings {
  const AppSettings({
    required this.outputRoot,
    required this.ocrLanguage,
    required this.templateProfile,
    required this.generateCsv,
    required this.autoOpenOutput,
  });

  final String outputRoot;
  final String ocrLanguage;
  final String templateProfile;
  final bool generateCsv;
  final bool autoOpenOutput;

  AppSettings copyWith({
    String? outputRoot,
    String? ocrLanguage,
    String? templateProfile,
    bool? generateCsv,
    bool? autoOpenOutput,
  }) {
    return AppSettings(
      outputRoot: outputRoot ?? this.outputRoot,
      ocrLanguage: ocrLanguage ?? this.ocrLanguage,
      templateProfile: templateProfile ?? this.templateProfile,
      generateCsv: generateCsv ?? this.generateCsv,
      autoOpenOutput: autoOpenOutput ?? this.autoOpenOutput,
    );
  }
}
