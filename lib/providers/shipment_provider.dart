import 'package:flutter/material.dart';
import '../models/shipment_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class ShipmentProvider with ChangeNotifier {
  List<Shipment> _allShipments = [];
  List<Shipment> _shipments = [];
  User? _currentUser;
  bool _isLoading = false;
  String? _error;

  List<Shipment> get shipments => _shipments;
  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Statistics for dashboard
  int get activeShipments =>
      _shipments.where((s) => s.status == 'In Transit').length;

  int get violationsDetected => 0;

  int get deliveredToday =>
      _shipments.where((s) => s.status == 'Delivered').length;

  // Initialize user from storage
  Future<void> initializeUser() async {
    _currentUser = await AuthService.getUser();
    notifyListeners();
  }

  // Set current user after login
  void setUser(User user) {
    _currentUser = user;
    notifyListeners();
  }

  // Fetch all shipments with role-based filtering
  Future<void> fetchShipments() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _allShipments = await ApiService.getShipments();
      _applyRoleBasedFilter();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // Apply role-based filtering
  void _applyRoleBasedFilter() {
    if (_currentUser == null) {
      _shipments = _allShipments;
      return;
    }

    final userRole = _currentUser!.role.toLowerCase();
    final userOrg = _currentUser!.organization?.toLowerCase() ?? '';

    print('🔍 Filtering shipments for role: $userRole, org: $userOrg');

    switch (userRole) {
      case 'hospital':
        // Hospitals see shipments going TO them
        _shipments = _allShipments.where((shipment) {
          return shipment.destination.toLowerCase() == userOrg;
        }).toList();
        print(
            '🏥 Hospital filter: ${_shipments.length} shipments for $userOrg');
        break;

      case 'manufacturer':
        // Manufacturers see shipments they manufactured
        _shipments = _allShipments.where((shipment) {
          return shipment.manufacturer.toLowerCase() == userOrg;
        }).toList();
        print(
            '🏭 Manufacturer filter: ${_shipments.length} shipments from $userOrg');
        break;

      case 'admin':
        // Admins see all shipments
        _shipments = _allShipments;
        print('👑 Admin: viewing all ${_shipments.length} shipments');
        break;

      default:
        // Default: show all
        _shipments = _allShipments;
        print('⚠️ Unknown role: showing all ${_shipments.length} shipments');
        break;
    }
  }

  // Refresh shipments
  Future<void> refreshShipments() async {
    await fetchShipments();
  }

  // Get shipment by ID
  Shipment? getShipmentById(String id) {
    try {
      return _shipments.firstWhere((s) => s.id == id);
    } catch (e) {
      return null;
    }
  }

  // Search shipments (searches within filtered results)
  List<Shipment> searchShipments(String query) {
    if (query.isEmpty) return _shipments;

    return _shipments.where((shipment) {
      return shipment.shipmentId.toLowerCase().contains(query.toLowerCase()) ||
          shipment.vaccine.toLowerCase().contains(query.toLowerCase()) ||
          shipment.status.toLowerCase().contains(query.toLowerCase());
    }).toList();
  }

  // Filter by status (filters within role-filtered results)
  List<Shipment> getShipmentsByStatus(String status) {
    return _shipments.where((s) => s.status == status).toList();
  }

  // Clear all data (for logout)
  void clearData() {
    _allShipments = [];
    _shipments = [];
    _currentUser = null;
    _error = null;
    notifyListeners();
  }
}
