import 'package:flutter/material.dart';
import '../models/shipment_model.dart';

Color colorForStatus(String status) {
  switch (Shipment.normalizeStatus(status)) {
    case 'in transit':
      return Colors.blue;
    case 'delivered':
      return Colors.green;
    case 'delayed':
      return Colors.red;
    case 'temperature alert':
      return Colors.orange;
    default:
      return Colors.grey;
  }
}

IconData iconForStatus(String status) {
  switch (Shipment.normalizeStatus(status)) {
    case 'in transit':
      return Icons.local_shipping;
    case 'delivered':
      return Icons.check_circle;
    case 'delayed':
      return Icons.access_time;
    case 'temperature alert':
      return Icons.warning_amber;
    default:
      return Icons.info_outline;
  }
}

// Status icon on a tinted rounded square
class StatusIcon extends StatelessWidget {
  final String status;

  const StatusIcon({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = colorForStatus(status);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(iconForStatus(status), color: color, size: 28),
    );
  }
}

// Status text in a tinted pill; [small] for tight layouts
class StatusChip extends StatelessWidget {
  final String status;
  final bool small;

  const StatusChip({super.key, required this.status, this.small = false});

  @override
  Widget build(BuildContext context) {
    final color = colorForStatus(status);
    return Container(
      padding: small
          ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(small ? 6 : 8),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: small ? 11 : 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
