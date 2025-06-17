import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'local_storage.dart';
import 'firebase_service.dart';

class ConnectivityStatus {
  final bool isOnline;
  final bool isSyncing;

  ConnectivityStatus({
    required this.isOnline,
    required this.isSyncing,
  });
}

class ConnectivityService {
  final Connectivity _connectivity = Connectivity();
  late final FirebaseService _firebaseService;
  late final LocalStorage _localStorage;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _isOnline = true;
  bool _isSyncing = false;

  // 상태 변경 스트림
  final _statusController = StreamController<ConnectivityStatus>.broadcast();
  Stream<ConnectivityStatus> get statusStream => _statusController.stream;

  // 싱글톤 패턴
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  Future<void> initialize() async {
    _localStorage = await LocalStorage.instance;
    _firebaseService = FirebaseService(localStorage: _localStorage);
    _isOnline = await _checkConnection();
    _notifyStatusChange();

    _subscription = _connectivity.onConnectivityChanged.listen((results) async {
      final wasOnline = _isOnline;
      _isOnline = !results.contains(ConnectivityResult.none);
      _notifyStatusChange();

      if (!wasOnline && _isOnline) {
        await _syncWithFirebase();
      }
    });
  }

  void _notifyStatusChange() {
    _statusController.add(ConnectivityStatus(
      isOnline: _isOnline,
      isSyncing: _isSyncing,
    ));
  }

  Future<bool> _checkConnection() async {
    final result = await _connectivity.checkConnectivity();
    return result != ConnectivityResult.none;
  }

  Future<void> _syncWithFirebase() async {
    _isSyncing = true;
    _notifyStatusChange();

    try {
      // Sync ideas
      final ideas = await _localStorage.getIdeas();
      for (var idea in ideas) {
        await _firebaseService.updateIdea(idea);
      }

      // Sync categories
      final categories = await _localStorage.getCategories();
      for (var category in categories) {
        await _firebaseService.updateCategory(category);
      }
    } catch (e) {
      debugPrint('Error syncing with Firebase: $e');
    } finally {
      _isSyncing = false;
      _notifyStatusChange();
    }
  }

  bool get isOnline => _isOnline;
  bool get isSyncing => _isSyncing;

  void dispose() {
    _subscription?.cancel();
    _statusController.close();
  }
}
