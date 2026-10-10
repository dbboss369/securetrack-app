import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/shipment_provider.dart';
import '../models/shipment_model.dart';

class ShipmentDetailPage extends StatelessWidget {
  final String shipmentId;

  const ShipmentDetailPage({Key? key, required this.shipmentId})
      : super(key: key);

  // Vaccine cold-chain range in °C
  static const _minSafeTemp = 2;
  static const _maxSafeTemp = 8;

  Color _getStatusColor(String status) {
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

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ShipmentProvider>(context);
    final shipment = provider.getShipmentById(shipmentId);

    if (shipment == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Shipment Details'),
          backgroundColor: const Color(0xFF2196F3),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text('Shipment not found'),
        ),
      );
    }

    final statusColor = _getStatusColor(shipment.status);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Shipment Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF2196F3),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeader(shipment, statusColor),
            const SizedBox(height: 16),
            _buildDetailsContent(shipment),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Shipment shipment, Color statusColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [statusColor, statusColor.withOpacity(0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: statusColor.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            shipment.shipmentId,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            shipment.vaccine,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Quantity: ${shipment.quantity} units',
            style: const TextStyle(
              fontSize: 14,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsContent(Shipment shipment) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTemperatureCard(shipment),
          const SizedBox(height: 16),
          _buildRouteCard(shipment),
          const SizedBox(height: 16),
          _buildShipmentDetailsCard(shipment),
        ],
      ),
    );
  }

  Widget _buildTemperatureCard(Shipment shipment) {
    final temperature = shipment.temperature;
    final Color tempColor;
    final String rangeStatus;
    if (temperature == null) {
      tempColor = Colors.grey[600]!;
      rangeStatus = 'No reading yet';
    } else if (temperature >= _minSafeTemp && temperature <= _maxSafeTemp) {
      tempColor = Colors.green[600]!;
      rangeStatus = 'Within safe range';
    } else {
      tempColor = Colors.red[600]!;
      rangeStatus = 'Out of safe range';
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.thermostat, color: tempColor, size: 32),
              const SizedBox(width: 12),
              const Text(
                'Current Temperature',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            temperature == null
                ? '--'
                : '${temperature.toStringAsFixed(1)}°C',
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: tempColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            rangeStatus,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: tempColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Target Range: $_minSafeTemp-$_maxSafeTemp°C',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteCard(Shipment shipment) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Route',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          _buildRouteItem(
            shipment.origin,
            'Origin',
            Colors.green,
            true,
          ),
          Container(
            margin: const EdgeInsets.only(left: 11),
            height: 40,
            width: 2,
            color: Colors.grey[300],
          ),
          _buildRouteItem(
            shipment.destination,
            'Destination',
            Colors.blue,
            false,
          ),
        ],
      ),
    );
  }

  Widget _buildRouteItem(
      String location, String label, Color color, bool isOrigin) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
          child: Icon(
            isOrigin ? Icons.location_on : Icons.place,
            color: Colors.white,
            size: 16,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              location,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildShipmentDetailsCard(Shipment shipment) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Shipment Details',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          _buildDetailRow('Manufacturer', shipment.manufacturer),
          _buildDetailRow(
            'Manufacturing Date',
            DateFormat('MMM dd, yyyy').format(shipment.manufacturingDate),
          ),
          _buildDetailRow(
            'Expiry Date',
            DateFormat('MMM dd, yyyy').format(shipment.expiryDate),
          ),
          _buildDetailRow('Quantity', '${shipment.quantity} units'),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
