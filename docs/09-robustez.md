# Robustez (reglas que no se deben romper)

Resumen de lo que protege la app frente a datos raros, doble clic y respuestas tardías. Cada punto tiene prueba automática.

## API (`packages/crm_api`)
- `ApiClient` decide por **status**, no por el cuerpo: 204/vacío = éxito; 2xx que no es JSON = `DecodeFailure`; 429 y 5xx se reintentan en GET.
- DTOs leen con `jsonStr/jsonInt/jsonBool` (`core/json_read.dart`): un campo con tipo inesperado no tumba el listado.
- `fetchAllPages` corta por `meta.hasNext`, por página vacía o si la API repite la página; acepta `keyOf` para quitar duplicados.
- `Session.refresh` es de vuelo único (varias 401 simultáneas = un solo refresh).
- Carnet siempre codificado en la URL y validado antes de llamar.

## Entradas (`packages/ui`)
- Montos: `AppInput.parseAmount/normalizeAmount` aceptan `1.234,56`, `1,234.56` y `100.50`; el API recibe texto con punto decimal.
- Nombres: letras Unicode (acentos, ñ, apóstrofos); se limpian caracteres de control al pegar.
- Búsqueda: tope de 80 caracteres y debounce de 180 ms (`AppSearchField`).
- `AppSelectField` tolera un valor que ya no está en el catálogo (muestra "Selecciona...") y opciones repetidas.

## Envíos y carreras (`apps/crm_app`)
- Alta de prospecto, gestión individual/masiva, cita y agendado masivo: un segundo envío mientras hay uno en curso se ignora (VM `_saving` + botón con `loading`).
- Los view models usan `DisposeSafeNotifier`: una respuesta tardía tras cerrar la pantalla no lanza.
- Las recargas llevan un número de secuencia: una respuesta vieja no pisa a la nueva.
- Si no se puede validar si el cliente existe, **no** se crea el prospecto (evita duplicados).
- Si el guardado masivo falla a medias, la tabla se recarga.

## Agenda
- No se agenda ni se mueve una cita a una hora que ya empezó, ni a sábado o domingo. Calendarios y grilla muestran esos días/horas apagados; el panel propone la primera hora libre.
- Montos se muestran como `5.000,00` (AppInput.formatMoney).
- Agendado masivo: se valida antes (pasado, horas repetidas en el lote, horas ocupadas). Si falla a medias, se recarga y el reintento solo envía lo que falta.
- El API de visitas solo guarda fecha/hora de inicio y grupo. **Hora fin, motivo y notas aún no se guardan**; el panel lo avisa.

## Pendiente del backend
Para persistir lo anterior en `visitas-mensuales`: `motivo` (texto), `notas` (texto), `fchHhFin` (datetime).

## Limitaciones conocidas
- `fetchAllPages(onTruncated)` existe pero no está conectado a un aviso en pantalla.
- Un monto vaciado en edición no se envía como "borrar" (limitación del PATCH actual).