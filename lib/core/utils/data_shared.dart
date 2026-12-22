import 'dart:async';
import 'package:english_connect/core/core.dart';
import 'package:flutter/material.dart';

class DataShared extends ChangeNotifier {
  static final instance = DataShared._internal();

  NetworkConnectionStatus networkStatus = NetworkConnectionStatus.connected;
  StreamSubscription? networkStream;

  DataShared._internal();

  Future<void> loadInititalData() async {
    networkStatus = await NetworkConnectionService.instance.getStatus();
    _observeNetworkConnection();
    notifyListeners();
  }

  void _observeNetworkConnection() {
    networkStream?.cancel();
    networkStream = NetworkConnectionService.instance
        .observeNetworkConnectionStatus((status) {
          if (networkStatus != status) {
            networkStatus = status;
            notifyListeners();
          }
        });
  }

  @override
  void dispose() {
    networkStream?.cancel();
    networkStream = null;
    super.dispose();
  }
}
