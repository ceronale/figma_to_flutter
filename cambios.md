# Cambios de modelo GesCom (DIM)

Bitácora de mejoras al esquema / catálogos.

## Objetivo final: base de datos limpia

Al cerrar este proceso queremos una BD **estructuralmente limpia**:

1. **Se entienda sola** — cada tabla/DIM tiene un rol; las FKs cuentan la historia.
2. **Sin basura estructural** — quitar tablas/columnas que no aportan; PKs/FKs donde importa.
3. **Hechos alineados a dims** — claves reales (grupo, oficial, status…), no textos sueltos donde debería haber FK.
4. **Datos de prueba = después** — seeds/universos Ana vs Excel **no** son el foco ahora.

### Definición de “limpia” (checklist — estructura)

| # | Área | Estado |
|---|------|--------|
| 1 | Mega ↔ Grupo (grupo opcionalmente con mega) | ✅ |
| 2 | Pipeline status / esp / terna con PK + FK compuesta | ✅ |
| 3 | Cliente: solo grupo (mega derivado); sin `COD_MEGA` en cliente | ✅ |
| 4 | ~~Unificar seeds~~ | ⏸️ Diferido (datos, no estructura) |
| 5 | Oficial: FK real por `CARNET` (PERFIL/FORM/bitácora); correo UNIQUE | ✅ |
| 6 | **DIM_HH eliminada**; tipo contacto OK en FORM/visita | ✅ |
| 7 | PKs / FKs en satélites críticos (perfil, contactos, etc.) | ✅ |
| 8 | Status 4 Completado: eliminado del modelo (migrar → 1) | ✅ |
| 9 | Rebuild schema verificado | ⏸️ Docker Desktop apagado (DDL estático OK) |

Orden sugerido (estructura): **9** (verificar). Seeds (#4) cuando toque datos.

**Total modelo:** **21 tablas** (se eliminó `DIM_HH`). Fuente: `api/_extract/docker-azure-sql/init/modelo.clean.sql`.

**ER para API (preferir SQL):** [`docs/api/modelo-er-gescom.sql`](docs/api/modelo-er-gescom.sql) · opcional Mermaid: [`modelo-er-gescom.md`](docs/api/modelo-er-gescom.md).

> Mantener este archivo al día en cada cambio de estructura.

---

## Tablas que sobran (fuera de pantallas Flutter) — 5

Flutter **no las llama**. OpenAPI las expone; ninguna alimenta gestiones/cartera/agenda de producto.

| Tabla | Depende de | ¿Alguien depende? | Para qué sería / nota |
|-------|------------|-------------------|------------------------|
| `PARETO_CLTE` | `BD_CLIENTE` | Nadie | Flag Pareto por periodo; hoja aislada |
| `INTERACCION_FINANCIERA` | `BD_CLIENTE` | Nadie | Movimientos $ (ETL) |
| `RESUMEN_FINANCIERO` | `BD_CLIENTE` | Nadie | Captaciones/colocaciones (ETL) |
| `SISTEMA_FINANCIERO_BANCO` | `BD_CLIENTE` | Nadie | Posición por banco (ETL) |
| `VISITA_HIST` | `VISITA` (+ grupo, tipo contacto) | Nadie | Espejo 1:1 de visita; no historial multi-fila |

```text
BD_CLIENTE ── PARETO / INTERACCION / RESUMEN / SISTEMA_BANCO   (hojas)
VISITA ────── VISITA_HIST                                      (espejo)
```

Opciones: conservar (ETL banco) · DROP del demo CRM · rediseñar `VISITA_HIST`.

---

## Tablas que se usan en la aplicación — 16

| Tabla | Uso en la app |
|-------|----------------|
| `DIM_OFICIAL` | Actor: carnet + correo de sesión; dueño de cartera |
| `DIM_STATUS` | Chips / filtros: Por Contactar, En Proceso, Negocio Logrado |
| `DIM_STATUS_ESPECIFICO` | Subestado obligatorio en PATCH (terna) |
| `DIM_ACCION_COMERC` | Producto/acción de la gestión |
| `DIM_STATUS_ACCION_COMERCIAL` | Permisos terna acción×status×esp (API valida) |
| `DIM_TIPO_CONTACTO` | Canal en form y visitas |
| `DIM_GRUPO_ECONOMICO` | Agenda (visitas por grupo) + etiqueta en listas |
| `DIM_MEGA_GRUPO_ECONOMICO` | Mega vía grupo (FK); la app no lista `/dim-mega` sola |
| `BD_CLIENTE` | Maestro cliente; altas / join en listas |
| `PERFIL_CLTE_MERCANTIL` | **Cartera** del oficial (`CARNET_OFICIAL`) |
| `FORM_ACCION_COMERCIAL` | Corazón CRM: gestiones, resumen, activos, logrados, editar, alta |
| `FORM_…_BITACORA` | Historial: la **API escribe** al PATCH; la app no lee `/bitacoras` |
| `GESTION_MENSUAL_VISITA` | Agenda: listar / crear / editar / mover citas |
| `CLTE_PRODUC` | Drawer detalle: pestaña Productos |
| `CONTACTO_CLTE` | Drawer detalle: contactos / categoría / tipo relación |
| `POSICION_DIARIA` | Drawer detalle: posición / saldos |

Pantallas ↔ tablas (resumen):

| Pantalla | Tablas principales |
|----------|-------------------|
| Resumen | `FORM` (+ dims status/acción; pivote API) |
| Negocios activos / logrados | `FORM`, `BD_CLIENTE`, `GRUPO`, dims |
| Alta / editar gestión | `FORM`, ternas, `TIPO_CONTACTO`, `CLIENTE`/`PERFIL` |
| Agenda | `VISITA`, `GRUPO`, `TIPO_CONTACTO` |
| Detalle cliente (drawer) | `CONTACTO`, `PRODUC`, `POSICION` (+ cliente) |

---

## Historial de cambios

---

## 2026-12-07 — FORM.CORREO + oficial (nombres claros)

```text
DIM_OFICIAL.CARNET_OFICIAL = identidad (PK)
DIM_OFICIAL.CORREO         = login / actor UNIQUE
DIM_OFICIAL.NOM_OFICIAL    = nombre display

FORM/BITACORA.CARNET_OFICIAL = dueño (FK)
FORM/BITACORA.CORREO         = denorm del actor (antes NOM_OFICIAL)

PERFIL.CARNET_OFICIAL = cartera (FK); sin NOM_OFICIAL denorm
```

- Script: `tool/api/alter-form-correo.sql`
- Pendiente API: OpenAPI/Java form `nomOficial` → `correo`; #9 rebuild Docker

---

## 2026-12-07 — PERFIL sin NOM + PKs financieras

### Cambio

- DROP `PERFIL.NOM_OFICIAL`
- PKs en interaccion / posicion / resumen / sistema_banco
- `VISITA_HIST.COD_GRUPO` → FK grupo
- Script: `tool/api/alter-perfil-financieras.sql`

---

## 2026-12-07 — #7 Satélites: PKs/FKs + sin NOM_OFICIAL en cliente

### Regla

```text
VISITA.COD_GRUPO / ID_TIPO_CONTACTO  → FK
CONTACTO (ID_CLTE, ID_RELAC)         → PK + FK cliente
PRODUC   (ID_CLTE, COD_TIPO_PRODUC)  → PK + FK cliente
PARETO   (ID_CLTE, PERIODO, TIPO)    → PK + FK cliente
CLIENTE.NOM_OFICIAL                  → DROP (cartera = PERFIL)
```

### Cambio

- `modelo.clean.sql`: PKs/FKs anteriores; `PARETO` después de `BD_CLIENTE`; sin `NOM_OFICIAL` en cliente
- Script BD existente: `tool/api/alter-satelites-pk.sql`
- Seeds / generador Excel sin `NOM_OFICIAL` en `BD_CLIENTE`

### Nota

- PKs financieras → resuelto después en entrada «PERFIL sin NOM + PKs financieras».

---

## 2026-12-07 — #8 Status 4 Completado fuera del modelo

### Veredicto

Producto = **3 status**. Completado era legado UI (Flutter ya lo mapeaba a Por Contactar).

```text
1 Por Contactar  → esp 1 Contactado
2 En Proceso     → esp 2 Cita agendada | esp 3 Propuesta enviada
3 Negocio Logrado→ esp 4 Negocio logrado
```

### Cambio

- Migrar FORM/bitácora `ID_STATUS=4` → `1` + esp `1`
- DROP ternas `(…,4,5)`, esp `5`, status `4`
- Script: `tool/api/alter-drop-status-4.sql`
- Seeds / canon / generador alineados a 3 status

---

## 2026-12-07 — Oficial: clave = CARNET (no el nombre)

### Regla estructural

```text
DIM_OFICIAL.CARNET_OFICIAL  = identidad (PK)
DIM_OFICIAL.CORREO          = UNIQUE
PERFIL.CARNET_OFICIAL       → FK oficial   (cartera)
FORM.CARNET_OFICIAL         → FK oficial   (dueño gestión)
BITACORA.CARNET_OFICIAL     → FK oficial
NOM_OFICIAL en hechos       = solo etiqueta (no FK)
```

### Cambio

- `UNIQUE (CORREO)` en dim oficial
- PK + FK oficial en `PERFIL`
- Columna nueva `CARNET_OFICIAL` + FK en FORM y BITACORA
- Script BD existente: `tool/api/alter-oficial-fk.sql`
- Entities Java alineadas (campo `carnetOficial`)

### Pendiente relacionado

- ~~`BD_CLIENTE.NOM_OFICIAL`~~ → quitado en #7.

---

## 2026-12-07 — Eliminar `DIM_HH`

### Veredicto

Basura útil-cero para este CRM:

- Flutter **no** llama `/dim-hh`
- Ninguna tabla apunta con FK a `ID_HH`
- La hora real está en `FORM.HH_CITA` (texto) y `VISITA.FCH_HH_VISITA` (datetime)

### Cambio

- DROP tabla + fuera de `modelo.clean.sql` / seeds
- Borrado Java (`DimHh*`) + tests + OpenAPI (`/dim-hh`)
- Script BD existente: `tool/api/drop-dim-hh.sql`

---

## 2026-12-07 — Organización: Mega ↔ Grupo

### Regla de negocio

| Relación | Cardinalidad | Notas |
|----------|--------------|--------|
| Mega → Grupo | 1 → 0..N | Un mega puede tener varios grupos |
| Grupo → Mega | N → 0..1 | Un grupo **puede o no** tener mega (`COD_MEGA_GRUPO` NULL) |
| Cliente → Grupo | N → 0..1 | Un cliente **pertenece a un grupo o no** |

### Cambio técnico

- `INT_NEG_DIM_GRUPO_ECONOMICO.COD_MEGA_GRUPO` (nullable) + FK a mega.
- Scripts: `tool/api/alter-grupo-mega-fk.sql`, seeds actualizados.
- API: `DimGrupoEconomicoResponse.codMegaGrupo`.

### Pendiente

- ~~`CLIENTE.COD_MEGA_GRUPO`~~ → resuelto en entrada «Cliente mega derivado».

---

## 2026-12-07 — Cliente: mega derivado del grupo

### Regla

```text
CLIENTE.COD_GRUPO  →  opcional
MEGA del cliente   →  solo vía DIM_GRUPO.COD_MEGA_GRUPO (nunca columna propia)
```

### Cambio técnico

- DROP `INT_NEG_BD_CLIENTE.COD_MEGA_GRUPO` (+ FK a mega)
- Script: `tool/api/alter-cliente-mega-derived.sql`
- Seeds sin mega en cliente
- API: escribe solo `codGrupo`; en lectura `codMegaGrupo` se **deriva** del grupo (compat respuesta)
- Body `codMegaGrupo` en create/update/patch se **ignora**

---

## 2026-12-07 — Pipeline: Status / Esp / Acción / Terna (claridad)

### Cómo leerlo (objetivo del modelo)

```text
ACCION_COMERC          → qué producto/acción es
STATUS                 → estados macro (chips)
STATUS_ESPECIFICO      → subestados; cada uno pertenece a UN status
STATUS_ACCION_COMERCIAL→ matriz de PERMISO:
                         esta acción + este status + este esp  = válido
```

No son cuatro listas sueltas: la cuarta tabla dice **qué combinaciones puede guardar el FORM**.

```text
STATUS 1 Por Contactar ─┬─ esp 1 Contactado
STATUS 2 En Proceso    ─┼─ esp 2 Cita agendada
                        └─ esp 3 Propuesta enviada
STATUS 3 Negocio Logrado ─ esp 4 Negocio logrado
```

Defaults al cambiar status (Flutter/API): `1→1`, `2→2`, `3→4`.  
Bajo En Proceso también vale esp 3. Status 4 Completado → eliminado (#8).

### Qué estaba mal (poco claro / frágil)

1. Labels de status en seed base ≠ canon de producto (Abierto/En analisis vs Por Contactar/En Proceso).
2. `STATUS_ACCION_COMERCIAL` **sin PRIMARY KEY** en SQL (Java sí tenía `@IdClass`).
3. FKs sueltas a status y a esp por separado → se podía guardar terna con `status=2` + `esp=1` (esp de otro status).
4. Seeds de ternas incompletos / repartidos en varios scripts.

### Qué hicimos para que sea súper claro

| Mejora | Dónde |
|--------|--------|
| Unique `(ID_STATUS, ID_STATUS_ESP)` en esp | Impide romper el par padre |
| **PK** `(acción, status, esp)` en la terna | Una fila = un permiso único |
| **FK compuesta** `(status, esp)` → `STATUS_ESPECIFICO` | Imposible terna con esp de otro status |
| Seed canónico unificado | `tool/api/seed-pipeline-dims-canon.sql` |
| ALTER para BD ya creada | `tool/api/alter-status-accion-pk.sql` |
| Seed base alineado al canon | `api/_extract/.../02-seed.sql` |

### Cómo aplicar en local (BD ya levantada)

```powershell
# 1) Estructura terna
sqlcmd ... -i tool\api\alter-status-accion-pk.sql
# 2) Datos canónicos
sqlcmd ... -i tool\api\seed-pipeline-dims-canon.sql
# (si falta el enlace grupo→mega)
sqlcmd ... -i tool\api\alter-grupo-mega-fk.sql
```

### Canon status / esp

| idStatus | descripStatus | idStatusEsp | descripStatusEsp |
|----------|---------------|-------------|------------------|
| 1 | Por Contactar | 1 | Contactado |
| 2 | En Proceso | 2 | Cita agendada |
| 2 | En Proceso | 3 | Propuesta enviada |
| 3 | Negocio Logrado | 4 | Negocio logrado |


### Pendiente (siguientes pasos)

- [x] Status 4 Completado eliminado (`alter-drop-status-4.sql`).
- [x] Cliente: mega derivado del grupo (`alter-cliente-mega-derived.sql`).
- [x] DIM_OFICIAL: anclar FORM/PERFIL por carnet/correo (no por nombre).
- [x] **DIM_HH eliminada** (no usada; ver entrada 2026-12-07 abajo).
- [ ] TIPO_CONTACTO: OK para FORM/visita; contactos de ficha siguen en texto (opcional).
- [ ] #9 Rebuild schema verificado.
