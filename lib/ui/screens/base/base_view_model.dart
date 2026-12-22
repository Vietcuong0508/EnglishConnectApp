import 'package:english_connect/core/core.dart';
import 'package:flutter/material.dart';

class BaseViewModel extends ChangeNotifier {
  State? widgetState;
  ViewState _state = ViewState.idle;
  bool _isDisposed = false;

  ViewState get state => _state;
  bool get isDisposed => _isDisposed;

  void showDialog(DialogContent dialogContent) {
    final currentState = widgetState;
    if (currentState == null || !currentState.mounted) {
      return;
    }
    currentState.widget.showDialog(currentState.context, dialogContent);
  }

  void setState(ViewState state) {
    if (_isDisposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_isDisposed) {
      super.notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    widgetState = null;
    super.dispose();
  }
}
