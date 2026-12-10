import 'package:flutter/foundation.dart';

import 'app_feedback.dart';

/// Aviso en pantalla con su identificador.
@immutable
class AppFeedbackEntry {
  const AppFeedbackEntry(this.id, this.feedback);

  final int id;
  final AppFeedback feedback;
}

/// Cola de toasts. Muestra hasta [maxVisible] a la vez; el resto espera turno.
///
/// El tiempo de vida de cada aviso lo gestiona el widget (para poder pausarlo
/// con el mouse); este controlador solo sabe qué mostrar.
class AppFeedbackController extends ChangeNotifier {
  AppFeedbackController({this.maxVisible = 3}) : assert(maxVisible > 0);

  final int maxVisible;
  final List<AppFeedbackEntry> _visible = [];
  final List<AppFeedbackEntry> _pending = [];
  int _nextId = 1;
  bool _disposed = false;

  /// Avisos visibles, el más antiguo primero.
  List<AppFeedbackEntry> get entries => List.unmodifiable(_visible);

  int get pendingCount => _pending.length;

  /// Muestra [feedback]. Si ya hay uno idéntico visible lo reemplaza (se
  /// reinicia su tiempo en vez de apilar repetidos). Devuelve su id.
  int show(AppFeedback feedback) {
    final dup = _visible.indexWhere((e) => e.feedback.sameContentAs(feedback));
    final entry = AppFeedbackEntry(_nextId++, feedback);
    if (dup >= 0) {
      _visible[dup] = entry;
    } else if (_pending.any((e) => e.feedback.sameContentAs(feedback))) {
      return _pending
          .firstWhere((e) => e.feedback.sameContentAs(feedback))
          .id;
    } else if (_visible.length < maxVisible) {
      _visible.add(entry);
    } else {
      _pending.add(entry);
    }
    _notify();
    return entry.id;
  }

  void success(String message, {String? title}) =>
      show(AppFeedback.success(message, title: title));

  void warning(String message, {String? title}) =>
      show(AppFeedback.warning(message, title: title));

  void error(
    String message, {
    String? title,
    String? actionLabel,
    VoidCallback? onAction,
  }) =>
      show(
        AppFeedback.error(
          message,
          title: title,
          actionLabel: actionLabel,
          onAction: onAction,
        ),
      );

  void dismiss(int id) {
    final before = _visible.length + _pending.length;
    _visible.removeWhere((e) => e.id == id);
    _pending.removeWhere((e) => e.id == id);
    while (_visible.length < maxVisible && _pending.isNotEmpty) {
      _visible.add(_pending.removeAt(0));
    }
    if (before != _visible.length + _pending.length) _notify();
  }

  void clear() {
    if (_visible.isEmpty && _pending.isEmpty) return;
    _visible.clear();
    _pending.clear();
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
