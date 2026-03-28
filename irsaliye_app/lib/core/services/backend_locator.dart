import 'dart:io';

import 'package:path/path.dart' as p;

class BackendLaunchPlan {
  const BackendLaunchPlan({
    required this.executable,
    required this.argumentsPrefix,
    required this.backendRoot,
    this.tesseractCmd,
  });

  final String executable;
  final List<String> argumentsPrefix;
  final String backendRoot;
  final String? tesseractCmd;
}

class BackendLocator {
  Future<List<BackendLaunchPlan>> resolvePlans() async {
    final backendRoot = await _resolveBackendRoot();
    final tesseractCmd = await _resolveTesseractCommand(backendRoot);
    final plans = <BackendLaunchPlan>[];

    final bundledPythonCandidates = [
      p.join(backendRoot, 'runtime', 'python', 'python.exe'),
      p.join(backendRoot, 'runtime', 'python', 'bin', 'python3'),
      p.join(backendRoot, 'runtime', 'python', 'bin', 'python'),
      p.join(backendRoot, 'python', 'python.exe'),
      p.join(backendRoot, 'python', 'bin', 'python3'),
      p.join(backendRoot, 'python', 'bin', 'python'),
    ];

    for (final candidate in bundledPythonCandidates) {
      if (await File(candidate).exists()) {
        plans.add(
          BackendLaunchPlan(
            executable: candidate,
            argumentsPrefix: [p.join(backendRoot, 'app_backend', 'cli.py')],
            backendRoot: backendRoot,
            tesseractCmd: tesseractCmd,
          ),
        );
      }
    }

    if (Platform.isWindows) {
      plans.add(
        BackendLaunchPlan(
          executable: 'py',
          argumentsPrefix: ['-3', p.join(backendRoot, 'app_backend', 'cli.py')],
          backendRoot: backendRoot,
          tesseractCmd: tesseractCmd,
        ),
      );
    }

    plans.addAll([
      BackendLaunchPlan(
        executable: 'python3',
        argumentsPrefix: [p.join(backendRoot, 'app_backend', 'cli.py')],
        backendRoot: backendRoot,
        tesseractCmd: tesseractCmd,
      ),
      BackendLaunchPlan(
        executable: 'python',
        argumentsPrefix: [p.join(backendRoot, 'app_backend', 'cli.py')],
        backendRoot: backendRoot,
        tesseractCmd: tesseractCmd,
      ),
    ]);

    return plans;
  }

  Future<String> _resolveBackendRoot() async {
    final envRoot = Platform.environment['IRSALIYE_BACKEND_ROOT'];
    final candidates = [
      if (envRoot != null && envRoot.isNotEmpty) envRoot,
      p.join(File(Platform.resolvedExecutable).parent.path, 'backend'),
      File(Platform.resolvedExecutable).parent.path,
      p.join(Directory.current.path, '..'),
      Directory.current.path,
    ];

    for (final candidate in candidates) {
      final cliPath = p.normalize(p.join(candidate, 'app_backend', 'cli.py'));
      if (await File(cliPath).exists()) {
        return p.normalize(candidate);
      }
    }

    throw ProcessException(
      'python',
      [],
      'The local backend could not be found. Make sure the packaged backend is available beside the app.',
      1,
    );
  }

  Future<String?> _resolveTesseractCommand(String backendRoot) async {
    final envCmd = Platform.environment['IRSALIYE_TESSERACT_CMD'];
    if (envCmd != null && envCmd.isNotEmpty) {
      return envCmd;
    }

    final candidates = [
      p.join(backendRoot, 'runtime', 'tesseract', 'tesseract.exe'),
      p.join(backendRoot, 'runtime', 'tesseract', 'bin', 'tesseract'),
      p.join(backendRoot, 'tesseract', 'tesseract.exe'),
      p.join(backendRoot, 'tesseract', 'bin', 'tesseract'),
    ];

    for (final candidate in candidates) {
      if (await File(candidate).exists()) {
        return candidate;
      }
    }
    return null;
  }
}
