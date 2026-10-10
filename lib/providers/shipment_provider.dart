import 'package:flutter/material.dart';
import '../models/shipment_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class ShipmentProvider with ChangeNotifier {
  ShipmentProvider({this.onSessionExpired});

  // Called after the server rejects the saved token and the session is cleared
  final VoidCallback? onSessionExpired;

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
      _shipments.where((s) => s.hasStatus('In Transit')).length;

  int get violationsDetected => 0;

  int get deliveredToday =>
      _shipments.where((s) => s.hasStatus('Delivered')).length;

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
    } on UnauthorizedException {
      await logout();
      onSessionExpired?.call();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // Reload a single shipment (pull-to-refresh on its detail page). Other
  // errors are rethrown for the caller to show.
  Future<void> refreshShipment(String id) async {
    try {
      final updated = await ApiService.getShipmentById(id);
      _allShipments = [
        for (final shipment in _allShipments)
          shipment.id == id ? updated : shipment,
      ];
      _applyRoleBasedFilter();
      notifyListeners();
    } on UnauthorizedException {
      await logout();
      onSessionExpired?.call();
    }
  }

  // Log out: clear the saved session, the API token and in-memory data
  Future<void> logout() async {
    await AuthService.logout();
    ApiService.clearToken();
    clearData();
  }

  // Apply role-based filtering
  void _applyRoleBasedFilter() {
    _shipments = filterByRole(_allShipments, _currentUser);
  }

  // Returns the shipments a user may see. Fails closed: no user, an unknown
  // role, or a missing organization means no shipments.
  static List<Shipment> filterByRole(List<Shipment> shipments, User? user) {
    if (user == null) return [];

    final userRole = user.role.toLowerCase();
    final userOrg = user.organization?.toLowerCase() ?? '';

    switch (userRole) {
      case 'hospital':
        if (userOrg.isEmpty) return [];
        // Hospitals see shipments going TO them
        return shipments.where((shipment) {
          return shipment.destination.toLowerCase() == userOrg;
        }).toList();

      case 'manufacturer':
        if (userOrg.isEmpty) return [];
        // Manufacturers see shipments they manufactured
        return shipments.where((shipment) {
          return shipment.manufacturer.toLowerCase() == userOrg;
        }).toList();

      case 'admin':
        // Admins see all shipments
        return shipments;

      default:
        // Unknown role: show nothing
        return [];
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
          Shipment.normalizeStatus(shipment.status)
              .contains(Shipment.normalizeStatus(query));
    }).toList();
  }

  // Filter by status (filters within role-filtered results)
  List<Shipment> getShipmentsByStatus(String status) {
    return _shipments.where((s) => s.hasStatus(status)).toList();
  }

  // Clear all data (for logout)
  void clearData() {
    _allShipments = [];
    _shipments = [];
    _currentUser = null;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
}
