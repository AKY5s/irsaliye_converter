class BatchReport {
  BatchReport({
    required this.runId,
    required this.startedAt,
    required this.completedAt,
    required this.inputFolder,
    required this.outputFolder,
    required this.artifacts,
    required this.summary,
    required this.documents,
  });

  final String runId;
  final String startedAt;
  final String completedAt;
  final String inputFolder;
  final String outputFolder;
  final RunArtifacts artifacts;
  final BatchSummary summary;
  final List<DocumentResult> documents;

  factory BatchReport.fromMap(Map<String, dynamic> map) {
    return BatchReport(
      runId: map['runId'] as String? ?? '',
      startedAt: map['startedAt'] as String? ?? '',
      completedAt: map['completedAt'] as String? ?? '',
      inputFolder: map['inputFolder'] as String? ?? '',
      outputFolder: map['outputFolder'] as String? ?? '',
      artifacts: RunArtifacts.fromMap(map['artifacts'] as Map<String, dynamic>? ?? const {}),
      summary: BatchSummary.fromMap(map['summary'] as Map<String, dynamic>? ?? const {}),
      documents: (map['documents'] as List<dynamic>? ?? const [])
          .map((item) => DocumentResult.fromMap(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class RunArtifacts {
  RunArtifacts({
    required this.excelPath,
    required this.reviewPath,
    required this.logPath,
    required this.reportPath,
    required this.csvPath,
  });

  final String excelPath;
  final String reviewPath;
  final String logPath;
  final String reportPath;
  final String? csvPath;

  factory RunArtifacts.fromMap(Map<String, dynamic> map) {
    return RunArtifacts(
      excelPath: map['excelPath'] as String? ?? '',
      reviewPath: map['reviewPath'] as String? ?? '',
      logPath: map['logPath'] as String? ?? '',
      reportPath: map['reportPath'] as String? ?? '',
      csvPath: map['csvPath'] as String?,
    );
  }
}

class BatchSummary {
  BatchSummary({
    required this.totalFiles,
    required this.processedFiles,
    required this.successCount,
    required this.partialCount,
    required this.failedCount,
  });

  final int totalFiles;
  final int processedFiles;
  final int successCount;
  final int partialCount;
  final int failedCount;

  factory BatchSummary.fromMap(Map<String, dynamic> map) {
    return BatchSummary(
      totalFiles: map['totalFiles'] as int? ?? 0,
      processedFiles: map['processedFiles'] as int? ?? 0,
      successCount: map['successCount'] as int? ?? 0,
      partialCount: map['partialCount'] as int? ?? 0,
      failedCount: map['failedCount'] as int? ?? 0,
    );
  }
}

class DocumentResult {
  DocumentResult({
    required this.fileName,
    required this.receiverName,
    required this.receiverAddress,
    required this.receiverPhone,
    required this.extractionMethod,
    required this.status,
    required this.notes,
    required this.reviewRequired,
    required this.confidenceScore,
    required this.statusLabel,
    required this.summaryText,
    required this.nextStep,
    required this.methodLabel,
    required this.confidenceLabel,
    required this.readyForUse,
  });

  final String fileName;
  final String receiverName;
  final String receiverAddress;
  final String receiverPhone;
  final String extractionMethod;
  final String status;
  final String notes;
  final bool reviewRequired;
  final double confidenceScore;
  final String statusLabel;
  final String summaryText;
  final String nextStep;
  final String methodLabel;
  final String confidenceLabel;
  final bool readyForUse;

  factory DocumentResult.fromMap(Map<String, dynamic> map) {
    return DocumentResult(
      fileName: map['fileName'] as String? ?? '',
      receiverName: map['receiverName'] as String? ?? '',
      receiverAddress: map['receiverAddress'] as String? ?? '',
      receiverPhone: map['receiverPhone'] as String? ?? '',
      extractionMethod: map['extractionMethod'] as String? ?? '',
      status: map['status'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      reviewRequired: map['reviewRequired'] as bool? ?? false,
      confidenceScore: (map['confidenceScore'] as num?)?.toDouble() ?? 0,
      statusLabel: map['statusLabel'] as String? ?? '',
      summaryText: map['summaryText'] as String? ?? '',
      nextStep: map['nextStep'] as String? ?? '',
      methodLabel: map['methodLabel'] as String? ?? '',
      confidenceLabel: map['confidenceLabel'] as String? ?? '',
      readyForUse: map['readyForUse'] as bool? ?? false,
    );
  }
}

enum BackendEventType { runStarted, fileStarted, fileFinished, runFinished, runError }

class BackendProgressEvent {
  const BackendProgressEvent({
    required this.type,
    this.fileName,
    this.totalFiles,
    this.processedFiles,
    this.index,
    this.status,
    this.message,
    this.report,
  });

  final BackendEventType type;
  final String? fileName;
  final int? totalFiles;
  final int? processedFiles;
  final int? index;
  final String? status;
  final String? message;
  final BatchReport? report;
}
