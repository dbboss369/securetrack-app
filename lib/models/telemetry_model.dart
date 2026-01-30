class Telemetry {
  final String? id;
  final double temperature;
  final String location;
  final DateTime timestamp;

  Telemetry({
    this.id,
    required this.temperature,
    required this.location,
    required this.timestamp,
  });

  factory Telemetry.fromJson(Map<String, dynamic> json) {
    return Telemetry(
      id: json['_id'],
      temperature: (json['temperature'] ?? 0.0).toDouble(),
      location: json['location'] ?? '',
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'temperature': temperature,
      'location': location,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}
