import 'package:flutter/foundation.dart';
import 'package:ui/ui.dart';

import 'api_error_presenter.dart';

/// Canal de avisos para los ViewModels (toast). Los VMs dependen de esta
/// interfaz, no de widgets: en producción pinta toasts; en tests se registra.
abstract interface class FeedbackSink {
  void success(String message, {String? title});

  void warning(String message, {String? title});

  /// Error ya redactado. [onRetry] muestra el botón "Reintentar".
  void error(String message, {String? title, VoidCallback? onRetry});

  /// Falla de API / excepción: la traduce con [ApiErrorPresenter]. Ofrece
  /// "Reintentar" solo si [onRetry] existe y el error es reintentable.
  void failure(Object? error, {String? fallback, VoidCallback? onRetry});
}

/// Implementación de producción: encola toasts en [AppFeedbackController].
class ControllerFeedbackSink implements FeedbackSink {
  ControllerFeedbackSink(this._controller);

  final AppFeedbackController _controller;

  @override
  void success(String message, {String? title}) =>
      _controller.success(message, title: title);

  @override
  void warning(String message, {String? title}) =>
      _controller.warning(message, title: title);

  @override
  void error(String message, {String? title, VoidCallback? onRetry}) =>
      _controller.error(
        message,
        title: title,
        actionLabel: onRetry == null ? null : 'Reintentar',
        onAction: onRetry,
      );

  @override
  void failure(Object? error, {String? fallback, VoidCallback? onRetry}) {
    final m = ApiErrorPresenter.present(error, fallback: fallback);
    this.error(
      m.message,
      title: m.title,
      onRetry: m.retryable ? onRetry : null,
    );
  }
}

/// No hace nada (valor por defecto cuando no hay host de toasts).
class SilentFeedbackSink implements FeedbackSink {
  const SilentFeedbackSink();

  @override
  void success(String message, {String? title}) {}

  @override
  void warning(String message, {String? title}) {}

  @override
  void error(String message, {String? title, VoidCallback? onRetry}) {}

  @override
  void failure(Object? error, {String? fallback, VoidCallback? onRetry}) {}
}
