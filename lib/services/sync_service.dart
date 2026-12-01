import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'database_service.dart';
import 'sync_repository.dart';
import 'api_client.dart';

class SyncService {
  final DatabaseService _db;
  late final SyncRepository _repo;
  StreamSubscription? _connectivitySub;
  bool _isSyncing = false;

  SyncService(this._db) {
    // ADDED: real repository
    _repo = SyncRepository(ApiClient(), _db);
  }

  void startListening() {
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      final hasConnection = results.any((r) => r != ConnectivityResult.none);
      if (hasConnection) {
        Future.delayed(const Duration(seconds: 2), () => syncNow());
      }
    });
  }

  void dispose() {
    _connectivitySub?.cancel();
  }

  Future<void> syncNow() async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      // MODIFIED: real push then pull
      await _repo.syncNow();
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        // token expired – caller should redirect to login
        rethrow;
      }
      // keep pending items for later
    } finally {
      _isSyncing = false;
    }
  }
}
