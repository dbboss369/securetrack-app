import 'dart:developer' as developer;

// Lenient JSON readers: the backend may send numbers as strings, and a bad
// value should become null instead of failing the whole record
double? _parseDouble(dynamic value) {
  final number = value is num
      ? value.toDouble()
      : value is String
          ? double.tryParse(value.trim())
          : null;
  return number != null && number.isFinite ? number : null;
}

int _parseInt(dynamic value) => _parseDouble(value)?.toInt() ?? 0;

DateTime? _parseDate(dynamic value) =>
    value == null ? null : DateTime.tryParse(value.toString());

class Shipment {
  final String id;
  final String shipmentId;
  final String vaccine;
  final int quantity;
  final String manufacturer;
  final DateTime? manufacturingDate;
  final DateTime? expiryDate;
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
    this.manufacturingDate,
    this.expiryDate,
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

  // Missing or malformed fields become empty/null rather than throwing
  factory Shipment.fromJson(Map<String, dynamic> json) {
    return Shipment(
      id: json['_id']?.toString() ?? '',
      shipmentId: json['shipmentId']?.toString() ?? '',
      vaccine: json['vaccine']?.toString() ?? '',
      quantity: _parseInt(json['quantity']),
      manufacturer: json['manufacturer']?.toString() ?? '',
      manufacturingDate: _parseDate(json['manufacturingDate']),
      expiryDate: _parseDate(json['expiryDate']),
      origin: json['origin']?.toString() ?? '',
      destination: json['destination']?.toString() ?? '',
      temperature: _parseDouble(json['temperature']),
      status: json['status']?.toString() ?? 'pending',
      telemetry: _parseTelemetry(json['telemetry']),
    );
  }

  static List<Telemetry> _parseTelemetry(dynamic value) {
    if (value is! List) return [];

    final entries = <Telemetry>[];
    for (final entry in value) {
      try {
        entries.add(Telemetry.fromJson(entry));
      } catch (e) {
        developer.log('Skipping bad telemetry entry',
            name: 'Shipment', error: e);
      }
    }
    return entries;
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

  // Throws if the reading or its time is missing, so the entry is skipped
  // instead of shown with made-up values
  factory Telemetry.fromJson(Map<String, dynamic> json) {
    final temperature = _parseDouble(json['temperature']);
    final timestamp = _parseDate(json['timestamp']);
    if (temperature == null || timestamp == null) {
      throw FormatException(
          'Telemetry entry needs a temperature and timestamp: $json');
    }

    return Telemetry(
      temperature: temperature,
      timestamp: timestamp,
      location: json['location']?.toString(),
      latitude: _parseDouble(json['latitude']),
      longitude: _parseDouble(json['longitude']),
    );
  }
}
