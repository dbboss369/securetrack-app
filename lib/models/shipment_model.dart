import 'dart:developer' as developer;

class Shipment {
  final String id;
  final String shipmentId;
  final String vaccine;
  final int quantity;
  final String manufacturer;
  final DateTime manufacturingDate;
  final DateTime expiryDate;
  final String origin;
  final String destination;
  final double? temperature;
  final String status;
  final List<Telemetry> telemetry;

  Shipment({
    required this.id,
    required this.shipmentId,
    required this.vaccine,
    required this.quantity,
    required this.manufacturer,
    required this.manufacturingDate,
    required this.expiryDate,
    required this.origin,
    required this.destination,
    this.temperature,
    required this.status,
    this.telemetry = const [],
  });

  // Status in a comparable form: "IN_TRANSIT" and "In Transit" -> "in transit"
  static String normalizeStatus(String status) =>
      status.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), ' ');

  bool hasStatus(String other) =>
      normalizeStatus(status) == normalizeStatus(other);

  factory Shipment.fromJson(Map<String, dynamic> json) {
    try {
      return Shipment(
        id: json['_id']?.toString() ?? '',
        shipmentId: json['shipmentId']?.toString() ?? '',
        vaccine: json['vaccine']?.toString() ?? '',
        quantity: json['quantity'] ?? 0,
        manufacturer: json['manufacturer']?.toString() ?? '',
        manufacturingDate: json['manufacturingDate'] != null
            ? DateTime.parse(json['manufacturingDate'])
            : DateTime.now(),
        expiryDate: json['expiryDate'] != null
            ? DateTime.parse(json['expiryDate'])
            : DateTime.now(),
        origin: json['origin']?.toString() ?? '',
        destination: json['destination']?.toString() ?? '',
        temperature: json['temperature']?.toDouble(),
        status: json['status']?.toString() ?? 'pending',
        telemetry: (json['telemetry'] as List<dynamic>?)
                ?.map((e) {
                  try {
                    return Telemetry.fromJson(e);
                  } catch (e) {
                    developer.log('Skipping bad telemetry entry',
                        name: 'Shipment', error: e);
                    return null;
                  }
                })
                .whereType<Telemetry>()
                .toList() ??
            [],
      );
    } catch (e) {
      developer.log('Failed to parse shipment: $json',
          name: 'Shipment', error: e);
      rethrow;
    }
  }
}

class Telemetry {
  final double temperature;
  final DateTime timestamp;
  final String? location;
  final double? latitude;
  final double? longitude;

  Telemetry({
    required this.temperature,
    required this.timestamp,
    this.location,
    this.latitude,
    this.longitude,
  });

  factory Telemetry.fromJson(Map<String, dynamic> json) {
    return Telemetry(
      temperature: (json['temperature'] ?? 0).toDouble(),
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
      location: json['location']?.toString(),
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
    );
  }
}
