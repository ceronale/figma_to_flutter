import 'package:flutter/foundation.dart';

import '../../data/repositories/resumen_app_repository.dart';

/// Estado y comandos del Resumen (KPIs + embudo).
class ResumenViewModel extends ChangeNotifier {
  ResumenViewModel({required ResumenDataSource resumen}) : _resumen = resumen;

  final ResumenDataSource _resumen;

  bool _loading = true;
  bool _error = false;
  String? _errorMessage;
  ResumenSnapshot? _data;

  bool get loading => _loading;
  bool get hasError => _error;
  String? get errorMessage => _errorMessage;
  ResumenSnapshot? get data => _data;

  Future<void> load() async {
    _loading = true;
    _error = false;
    _errorMessage = null;
    notifyListeners();

    final result = await _resumen.load();
    result.when(
      ok: (snap) {
        _data = snap;
        _loading = false;
      },
      err: (e) {
        _loading = false;
        _error = true;
        _errorMessage = e.toString();
      },
    );
    notifyListeners();
  }
}
