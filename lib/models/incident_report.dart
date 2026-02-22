class IncidentReport {
  final int reportId;
  final int stationId;
  final int typeId;
  final String stationName;
  final String typeName;
  final String severity;
  final String reporterName;
  final String description;
  final String? evidencePhoto;
  final String timestamp;
  final String? aiResult;
  final double aiConfidence;

  IncidentReport({
    required this.reportId,
    required this.stationId,
    required this.typeId,
    required this.stationName,
    required this.typeName,
    required this.severity,
    required this.reporterName,
    required this.description,
    this.evidencePhoto,
    required this.timestamp,
    this.aiResult,
    required this.aiConfidence,
  });

  factory IncidentReport.fromJson(Map<String, dynamic> json) {
    return IncidentReport(
      reportId: int.parse(json['report_id'].toString()),
      stationId: int.parse(json['station_id'].toString()),
      typeId: int.parse(json['type_id'].toString()),
      stationName: json['station_name'] ?? '',
      typeName: json['type_name'] ?? '',
      severity: json['severity'] ?? '',
      reporterName: json['reporter_name'] ?? '',
      description: json['description'] ?? '',
      evidencePhoto: json['evidence_photo'],
      timestamp: json['timestamp'] ?? '',
      aiResult: json['ai_result'],
      aiConfidence: (json['ai_confidence'] ?? 0.0).toDouble(),
    );
  }
}