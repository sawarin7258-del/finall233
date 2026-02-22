class ViolationType {
  final int typeId;
  final String typeName;
  final String severity;

  ViolationType({
    required this.typeId,
    required this.typeName,
    required this.severity,
  });

  factory ViolationType.fromJson(Map<String, dynamic> json) {
    return ViolationType(
      typeId: int.parse(json['type_id'].toString()),
      typeName: json['type_name'],
      severity: json['severity'],
    );
  }
}