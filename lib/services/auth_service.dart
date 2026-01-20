import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../model/store.dart';
import '../model/employees.dart';
import 'supabase_service.dart';

enum AuthState {
  initial,
  authenticated,
  unauthenticated,
  offlineAuthenticated, // Authenticated but offline
  error
}

enum UserType {
  owner,
  employee
}

class AuthUser {
  final String id;
  final String email;
  final UserType type;
  final Store? store; // For employees - their assigned store
  final Employee? employee; // For employees
  final List<Store>? stores; // For owners - their stores

  AuthUser({
    required this.id,
    required this.email,
    required this.type,
    this.store,
    this.employee,
    this.stores,
  });

  bool get isOwner => type == UserType.owner;
  bool get isEmployee => type == UserType.employee;
}

class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final SupabaseClient _client = Supabase.instance.client;
  final Connectivity _connectivity = Connectivity();

  AuthState _authState = AuthState.initial;
  AuthUser? _currentUser;
  String? _lastError;

  AuthState get authState => _authState;
  AuthUser? get currentUser => _currentUser;
  String? get lastError => _lastError;
  bool get isAuthenticated => _authState == AuthState.authenticated || _authState == AuthState.offlineAuthenticated;
  bool get isOnline => _authState != AuthState.offlineAuthenticated;

  Future<void> initialize() async {
    try {
      // Check connectivity
      final connectivityResult = await _connectivity.checkConnectivity();
      final isOnline = connectivityResult != ConnectivityResult.none;

      // Try to restore auth state from cache
      await _restoreAuthState();

      if (_currentUser != null) {
        if (isOnline) {
          // Verify auth with server
          try {
            await _verifyAuthWithServer();
            _authState = AuthState.authenticated;
          } catch (e) {
            // If server verification fails but we have cached auth, treat as offline authenticated
            _authState = AuthState.offlineAuthenticated;
            _lastError = 'Unable to verify authentication with server. You are offline.';
          }
        } else {
          _authState = AuthState.offlineAuthenticated;
        }
      } else {
        _authState = AuthState.unauthenticated;
      }
    } catch (e) {
      _authState = AuthState.error;
      _lastError = e.toString();
    }

    notifyListeners();

    // Listen to connectivity changes
    _connectivity.onConnectivityChanged.listen((result) {
      _handleConnectivityChange(result);
    });

    // Listen to auth state changes from Supabase
    _client.auth.onAuthStateChange.listen((data) {
      _handleAuthStateChange(data.event);
    });
  }

  Future<void> _restoreAuthState() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final userId = prefs.getString('auth_user_id');
      final userEmail = prefs.getString('auth_user_email');
      final userType = prefs.getString('auth_user_type');

      if (userId != null && userEmail != null && userType != null) {
        UserType type = userType == 'owner' ? UserType.owner : UserType.employee;

        if (type == UserType.owner) {
          // Restore owner data
          final storesJson = prefs.getStringList('auth_owner_stores');
          List<Store>? stores;
          if (storesJson != null) {
            try {
              stores = storesJson.map((json) {
                final decoded = jsonDecode(json);
                return Store.fromJson(decoded);
              }).toList();
            } catch (e) {
              // Invalid cached data
              stores = null;
            }
          }

          _currentUser = AuthUser(
            id: userId,
            email: userEmail,
            type: type,
            stores: stores,
          );
        } else {
          // Restore employee data
          final employeeJson = prefs.getString('auth_employee_data');
          final storeJson = prefs.getString('auth_employee_store');
          Employee? employee;
          Store? store;

          if (employeeJson != null) {
            try {
              final decoded = jsonDecode(employeeJson);
              employee = Employee.fromJson(decoded);
            } catch (e) {
              employee = null;
            }
          }

          if (storeJson != null) {
            try {
              final decoded = jsonDecode(storeJson);
              store = Store.fromJson(decoded);
            } catch (e) {
              store = null;
            }
          }

          _currentUser = AuthUser(
            id: userId,
            email: userEmail,
            type: type,
            employee: employee,
            store: store,
          );
        }
      }
    } catch (e) {
      // Clear corrupted cache
      await clearAuthCache();
    }
  }

  Future<void> _verifyAuthWithServer() async {
    if (_currentUser == null) return;

    // Try to refresh the session
    final session = _client.auth.currentSession;
    if (session == null) {
      throw Exception('No valid session');
    }

    // Verify user still exists and is active
    if (_currentUser!.isEmployee && _currentUser!.employee != null) {
      // Check if employee is still active
      final response = await _client
          .from('employees')
          .select('is_active')
          .eq('id', _currentUser!.id)
          .single();

      if (!response['is_active']) {
        throw Exception('Employee account is deactivated');
      }
    }
  }

  void _handleConnectivityChange(dynamic result) {
    final wasOffline = _authState == AuthState.offlineAuthenticated;
    ConnectivityResult? status;

    if (result is List<ConnectivityResult>) {
      status = result.isNotEmpty ? result.first : ConnectivityResult.none;
    } else if (result is ConnectivityResult) {
      status = result;
    }

    final connectivityStatus = status ?? ConnectivityResult.none;
    final isOnline = connectivityStatus != ConnectivityResult.none;

    if (wasOffline && isOnline && _currentUser != null) {
      // Try to verify auth when coming back online
      _verifyAuthWithServer().then((_) {
        _authState = AuthState.authenticated;
        _lastError = null;
        notifyListeners();
      }).catchError((e) {
        _authState = AuthState.offlineAuthenticated;
        _lastError = 'Unable to verify authentication with server. You are offline.';
        notifyListeners();
      });
    } else if (!wasOffline && !isOnline && _currentUser != null) {
      // Going offline while authenticated
      _authState = AuthState.offlineAuthenticated;
      _lastError = 'You are now offline. Some features may be limited.';
      notifyListeners();
    }
  }

  void _handleAuthStateChange(AuthChangeEvent event) {
    if (event == AuthChangeEvent.signedOut) {
      clearAuthCache();
      _currentUser = null;
      _authState = AuthState.unauthenticated;
      notifyListeners();
    }
  }

  Future<void> clearAuthCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_user_id');
      await prefs.remove('auth_user_email');
      await prefs.remove('auth_user_type');
      await prefs.remove('auth_owner_stores');
      await prefs.remove('auth_employee_data');
      await prefs.remove('auth_employee_store');
    } catch (e) {
      // Ignore errors when clearing cache
    }
  }

  // Authentication methods
  Future<bool> loginOwner(String phone, String pin) async {
    try {
      _authState = AuthState.initial;
      _lastError = null;
      notifyListeners();

      final authResponse = await _client.auth.signInWithPassword(
        email: '$phone@dukakiganjani.com',
        password: '$pin@dukakiganjani',
      );

      if (authResponse.user != null) {
        // Get owner's stores
        final stores = await SupabaseService.getStoresForUser();

        _currentUser = AuthUser(
          id: authResponse.user!.id,
          email: authResponse.user!.email!,
          type: UserType.owner,
          stores: stores,
        );

        // Cache auth data
        await _cacheAuthData();

        _authState = AuthState.authenticated;
        notifyListeners();
        return true;
      } else {
        _authState = AuthState.unauthenticated;
        _lastError = 'Invalid credentials';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _authState = AuthState.error;
      _lastError = _getUserFriendlyError(e.toString());
      notifyListeners();
      return false;
    }
  }

  Future<bool> loginEmployee(String identifier, String pin) async {
    try {
      _authState = AuthState.initial;
      _lastError = null;
      notifyListeners();

      // Try to authenticate with Supabase
      String email;
      if (identifier.contains('@')) {
        email = identifier;
      } else {
        // Assume it's a phone number or username
        email = '$identifier@dukakiganjani.com';
      }

      final authResponse = await _client.auth.signInWithPassword(
        email: email,
        password: '$pin@dukakiganjani',
      );

      if (authResponse.user != null) {
        // Get employee data
        final employee = await SupabaseService.authenticateEmployee(
          username: identifier,
          pin: pin,
        );

        // Get employee's stores
        final stores = employee != null 
            ? await SupabaseService.getEmployeeStores(employee.id)
            : <Store>[];

        _currentUser = AuthUser(
          id: authResponse.user!.id,
          email: authResponse.user!.email!,
          type: UserType.employee,
          employee: employee,
          stores: stores,
          store: stores.isNotEmpty ? stores.first : null,
        );

        // Cache auth data
        await _cacheAuthData();

        _authState = AuthState.authenticated;
        notifyListeners();
        return true;
      } else {
        _authState = AuthState.unauthenticated;
        _lastError = 'Invalid credentials';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _authState = AuthState.error;
      _lastError = _getUserFriendlyError(e.toString());
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await _client.auth.signOut();
      await clearAuthCache();
      _currentUser = null;
      _authState = AuthState.unauthenticated;
      _lastError = null;
      notifyListeners();
    } catch (e) {
      // Even if sign out fails, clear local state
      await clearAuthCache();
      _currentUser = null;
      _authState = AuthState.unauthenticated;
      _lastError = null;
      notifyListeners();
    }
  }

  Future<void> _cacheAuthData() async {
    if (_currentUser == null) return;

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('auth_user_id', _currentUser!.id);
      await prefs.setString('auth_user_email', _currentUser!.email);
      await prefs.setString('auth_user_type', _currentUser!.isOwner ? 'owner' : 'employee');

      if (_currentUser!.isOwner && _currentUser!.stores != null) {
        final storesJson = _currentUser!.stores!.map((store) => jsonEncode(store.toJson())).toList();
        await prefs.setStringList('auth_owner_stores', storesJson);
      }

      if (_currentUser!.isEmployee) {
        if (_currentUser!.employee != null) {
          await prefs.setString('auth_employee_data', jsonEncode(_currentUser!.employee!.toJson()));
        }
        if (_currentUser!.store != null) {
          await prefs.setString('auth_employee_store', jsonEncode(_currentUser!.store!.toJson()));
        }
      }
    } catch (e) {
      // Ignore caching errors
    }
  }

  String _getUserFriendlyError(String error) {
    if (error.contains('Invalid login credentials')) {
      return 'Invalid username/phone or PIN. Please check and try again.';
    } else if (error.contains('network') || error.contains('connection')) {
      return 'Network connection error. Please check your internet connection.';
    } else if (error.contains('timeout')) {
      return 'Request timed out. Please try again.';
    } else if (error.contains('deactivated')) {
      return 'Your account has been deactivated. Please contact your administrator.';
    } else {
      return 'An error occurred. Please try again.';
    }
  }

  // Check if user can perform offline operations
  bool canPerformOfflineOperation() {
    return _authState == AuthState.offlineAuthenticated && _currentUser != null;
  }

  // Get offline message
  String getOfflineMessage() {
    if (_authState == AuthState.offlineAuthenticated) {
      return 'You are currently offline. Some features may be limited.';
    }
    return '';
  }
}
