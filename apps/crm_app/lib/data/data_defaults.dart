/// Valores por defecto de la capa de datos (única fuente).
///
/// Solo se usan cuando la API no entrega el dato; nunca sustituyen
/// catálogos (`dim-*`) que sí existen en la API.
abstract final class DataDefaults {
  /// Etiqueta de una acción comercial sin nombre.
  static const accionLabel = 'Acción';

  /// Etiqueta de un producto sin nombre ni código.
  static const productoLabel = 'Producto';

  /// `dim-tipos-contacto.idTipoContacto` con el que se crean las visitas
  /// desde la Agenda (1 = Presencial). La API exige el campo.
  static const visitaIdTipoContacto = 1;

  /// Tema de las visitas creadas por el agendado masivo.
  static const visitaMasivaTopic = 'Visita comercial';
}
