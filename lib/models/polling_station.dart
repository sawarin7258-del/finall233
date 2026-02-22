class PollingStation {
  final int stationId;
  final String stationName;
  final String zone;
  final String province;

  PollingStation({
    required this.stationId,
    required this.stationName,
    required this.zone,
    required this.province,
  });

  factory PollingStation.fromJson(Map<String, dynamic> json) {
    return PollingStation(
      stationId: int.parse(json['station_id'].toString()),
      stationName: json['station_name'],
      zone: json['zone'],
      province: json['province'],
    );
  }
}