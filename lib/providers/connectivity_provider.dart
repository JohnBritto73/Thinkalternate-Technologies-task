import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';

enum ConnectivityState {
  online,
  offline,
}

class ConnectivityNotifier extends StateNotifier<ConnectivityState> {
  final Connectivity _connectivity = Connectivity();
  StreamSubscription? _subscription;

  ConnectivityNotifier() : super(ConnectivityState.online) {
    _init();
  }

  void _init() async {
    // Initial check
    final result = await _connectivity.checkConnectivity();
    _updateStatus(result);

    // Stream subscription
    _subscription = _connectivity.onConnectivityChanged.listen((result) {
      _updateStatus(result);
    });
  }

  void _updateStatus(List<ConnectivityResult> results) {
    // If ApiService says we are simulating offline, force offline
    if (ApiService.instance.isOfflineSimulated) {
      state = ConnectivityState.offline;
      return;
    }

    if (results.isEmpty || results.contains(ConnectivityResult.none)) {
      state = ConnectivityState.offline;
    } else {
      state = ConnectivityState.online;
    }
  }

  // Allow forcing state from simulation controls
  void toggleSimulation(bool simulateOffline) {
    ApiService.instance.setOfflineSimulation(simulateOffline);
    if (simulateOffline) {
      state = ConnectivityState.offline;
    } else {
      _init(); // re-verify actual hardware connectivity
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final connectivityProvider = StateNotifierProvider<ConnectivityNotifier, ConnectivityState>((ref) {
  return ConnectivityNotifier();
});
