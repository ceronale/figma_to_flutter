# Inventario funcional — pantalla × función

Actor: `OF-10421` / `ana.torres@example.com` · siempre API (sin mock)  
Leyenda: **API** · **Local** · **Parcial** · **Pendiente API**

Estados UI: **Por Contactar · En Proceso · Negocio Logrado** (Completado fuera de producto).

---

## 1. Resumen

| Función | Estado | Detalle |
|---------|--------|---------|
| Cargar pantalla | **API** | `GET …/totales-accion-vs-status` **sin** `periodo` → toda la data del oficial |
| 4 KPIs | **API** | Misma fila `esTotal`; Gestiones = suma visibles (sin Completado) |
| Tabla embudo | **API** | Columnas: Por Contactar / En Proceso / Negocio logrado |
| Label alcance | **Local** | “Todas las gestiones” |

---

## 2. Negocios activos

| Función | Estado | Detalle |
|---------|--------|---------|
| Listar | **API** | `GET …/gestiones` (todas las páginas) + clientes/grupos |
| Filtro | **Local** | Solo status 1–2 |
| Paginación / buscar / filtros | **Local** | Sobre lista cargada. **Por hacer:** mover a API si crece el volumen (ver `qa-inconsistencias.md` §Pendiente #6) |
| Añadir prospecto | **API** | dims + POST registro |
| Detalle drawer | **API** | posiciones / productos / contactos |
| Editar / masivo | **API** | PATCH formularios `{idReg}` |

---

## 3. Negocios logrados

| Función | Estado | Detalle |
|---------|--------|---------|
| Listar | **API** | gestiones filtradas status 3 |
| Buscar / filtros / paginación | **Local** | Mismo backlog: API cuando escale |
| Editar | — | Solo lectura |

---

## 4. Agenda

| Función | Estado | Detalle |
|---------|--------|---------|
| Cargar | **API** | `GET /visitas-mensuales` |
| Crear / editar / mover | **API** | POST + PATCH |
| Masivo | **API** | Varios POST |
| Etiqueta | **Parcial** | Grupo económico, no cliente persona |
| Notas/motivo | **Local** | API no los persiste |

---

## Pedidos API abiertos

1. Deprecar `idStatus=4` Completado + migrar filas  
2. Agenda por cliente (`idClte` / `nomClte`) si Figma lo exige  
3. `GET …/cartera` 500  
4. Documentar RN-051 (seguimiento solo MANUAL)  
