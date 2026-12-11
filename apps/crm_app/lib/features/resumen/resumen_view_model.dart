import 'package:flutter/foundation.dart';

import '../../core/dispose_safe_notifier.dart';
import '../../core/feedback/api_error_presenter.dart';
import '../../data/repositories/resumen_app_repository.dart';

/// Estado y comandos del Resumen (KPIs + embudo).
class ResumenViewModel extends ChangeNotifier with DisposeSafeNotifier {
  ResumenViewModel({required ResumenDataSource resumen}) : _resumen = resumen;

  final ResumenDataSource _resumen;

  bool _loading = true;
  bool _error = false;
  String? _errorTitle;
  String? _errorMessage;
  ResumenSnapshot? _data;
  int _loadSeq = 0;

  bool get loading => _loading;
  bool get hasError => _error;
  String? get errorTitle => _errorTitle;
  String? get errorMessage => _errorMessage;
  ResumenSnapshot? get data => _data;

  Future<void> load() async {
    _loading = true;
    _error = false;
    _errorTitle = null;
    _errorMessage = null;
    notifyListeners();

    final seq = ++_loadSeq;
    final result = await _resumen.load();
    if (seq != _loadSeq) return; // llegó otra carga más nueva
    result.when(
      ok: (snap) {
        _data = snap;
        _loading = false;
      },
      err: (e) {
        _loading = false;
        final m = ApiErrorPresenter.present(e);
        _error = true;
        _errorTitle = 'No se pudo cargar el resumen';
        _errorMessage = m.message;
      },
    );
    notifyListeners();
  }
}
