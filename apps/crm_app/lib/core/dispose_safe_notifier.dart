import 'package:flutter/foundation.dart';

/// `ChangeNotifier` que ignora `notifyListeners()` tras `dispose()`.
///
/// Los view models lanzan llamadas a la API; si la pantalla se cierra antes
/// de que respondan, notificar a un notifier descartado lanza un error. Con
/// este mixin la respuesta tardía simplemente se descarta.
mixin DisposeSafeNotifier on ChangeNotifier {
  bool _isDisposed = false;

  bool get isDisposed => _isDisposed;

  @override
  void notifyListeners() {
    if (_isDisposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}