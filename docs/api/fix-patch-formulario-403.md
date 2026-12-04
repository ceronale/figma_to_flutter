# Fix API — PATCH formularios 403 (Editar gestión)

## Causa (código en `api/sistematica.tar.gz`)

Archivo: `FormularioAccionComercialService.java`

| Método | Regla de acceso |
|--------|-----------------|
| **GET** | `assertVisibleToActor`: `NOM_OFICIAL == correo` **o** cliente en cartera → OK |
| **PATCH/PUT** | `assertOwnedByActor`: solo `NOM_OFICIAL == correo` exacto |

En BD/seed, `NOM_OFICIAL` del formulario quedó como **nombre** (`Ana Torres`), no como **correo** (`ana.torres@example.com`).  
RN-036 dice que operativo = correo. Por eso:

- GET `idReg=1` → **200** (cliente en cartera de Ana)
- PATCH mismo id con `infoMsg.userId=ana.torres@example.com` → **403** (`Ana Torres` ≠ correo)

## Fix código (ya aplicado en extract local)

1. `assertOwnedByActor` acepta correo **o** el `DimOficial.nomOficial` (nombre de pila del seed).
2. Tras PATCH/PUT exitoso, reescribe `NOM_OFICIAL` al correo (RN-036).

## Fix datos (remoto / prod DESA) — hotfix SQL

```sql
-- Alinear NOM_OFICIAL operativo a correo (RN-036)
UPDATE GesCom.INT_NEG_FORM_ACCION_COMERCIAL
SET NOM_OFICIAL = N'ana.torres@example.com'
WHERE NOM_OFICIAL = N'Ana Torres';

-- (opcional) bitácora histórica
UPDATE GesCom.INT_NEG_FORM_ACCION_COMERC_BITACORA
SET NOM_OFICIAL = N'ana.torres@example.com'
WHERE NOM_OFICIAL = N'Ana Torres';
```

Con **solo el SQL**, el PATCH debería pasar aunque no redeployen el JAR (si la comparación es igualdad exacta con el correo).

Con **código + seed** nuevos, seed de formularios ya usa `ana.torres@example.com`.

## Cómo verificar

```bash
# GET (ya OK)
curl -s -H "Authorization: Bearer local" \
  "http://HOST:8091/formularios-accion-comercial/1?correo=ana.torres@example.com&carnetOficial=OF-10421"

# PATCH (debe pasar a 200 tras fix)
curl -s -X PATCH -H "Authorization: Bearer local" -H "Content-Type: application/json" \
  -d '{"infoMsg":{"id":"<uuid>","timestamp":"2026-12-04T15:00:00Z","canal":"API","appId":"sistematica-appl","userId":"ana.torres@example.com"},"data":{"coment":"QA ok"}}' \
  "http://HOST:8091/formularios-accion-comercial/1?correo=ana.torres@example.com&carnetOficial=OF-10421"
```

## Mensaje corto para el equipo API

> El 403 en `PATCH/PUT /formularios-accion-comercial/{idReg}` es porque `assertOwnedByActor` exige `NOM_OFICIAL == correo`, pero el seed tiene `NOM_OFICIAL = 'Ana Torres'`. El GET pasa por cartera.  
> **Hotfix inmediato:** UPDATE formularios (y bitácora) set `NOM_OFICIAL = 'ana.torres@example.com'` where nombre.  
> **Código:** aceptar también match con `DimOficial.nomOficial` y normalizar a correo al guardar (parche en `FormularioAccionComercialService`).
