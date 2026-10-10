import 'package:flutter/material.dart';
import '../models/shipment_model.dart';
import '../pages/shipment_detail_page.dart';
import 'status_style.dart';

// Tappable shipment summary that opens the detail page. [compact] is the
// short version used on the home page.
class ShipmentCard extends StatelessWidget {
  final Shipment shipment;
  final bool compact;

  const ShipmentCard({super.key, required this.shipment, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ShipmentDetailPage(shipmentId: shipment.id),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withValues(alpha: 0.1),
                spreadRadius: 1,
                blurRadius: 6,
                offset: compact ? Offset.zero : const Offset(0, 2),
              ),
            ],
          ),
          child: compact ? _buildCompact() : _buildFull(),
        ),
      ),
    );
  }

  String get _temperatureText => '${shipment.temperature!.toStringAsFixed(1)}°C';

  Widget _buildTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          shipment.shipmentId,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          shipment.vaccine,
          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildCompact() {
    return Row(
      children: [
        StatusIcon(status: shipment.status),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTitle(),
              const SizedBox(height: 6),
              Row(
                children: [
                  StatusChip(status: shipment.status, small: true),
                  const SizedBox(width: 8),
                  if (shipment.temperature != null) ...[
                    Icon(Icons.thermostat, size: 14, color: Colors.grey[500]),
                    const SizedBox(width: 4),
                    Text(
                      _temperatureText,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
      ],
    );
  }

  Widget _buildFull() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            StatusIcon(status: shipment.status),
            const SizedBox(width: 16),
            Expanded(child: _buildTitle()),
            StatusChip(status: shipment.status),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildInfoItem(
                Icons.business,
                'Manufacturer',
                shipment.manufacturer,
              ),
            ),
            Expanded(
              child: _buildInfoItem(
                Icons.inventory_2,
                'Quantity',
                '${shipment.quantity}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildInfoItem(
                Icons.location_on,
                'Origin',
                shipment.origin,
              ),
            ),
            const Icon(Icons.arrow_forward, size: 16, color: Colors.grey),
            const SizedBox(width: 8),
            Expanded(
              child: _buildInfoItem(
                Icons.place,
                'Destination',
                shipment.destination,
              ),
            ),
          ],
        ),
        if (shipment.temperature != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.thermostat, color: Colors.blue, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Current Temperature: $_temperatureText',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[500],
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
