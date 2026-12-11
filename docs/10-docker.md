# Docker (web)

Imagen = Flutter web + nginx (HTTP + HTTPS).  
Login Microsoft necesita **contexto seguro**: `https://…` o `http://localhost`.  
Por **IP** hay que usar **HTTPS** (si no: error `crypto` / `crypto_nonexistent`).

## Intranet (recomendado)

1. En una PC con internet:

```
docker compose -f docker-compose.yml -f docker-compose.build.yml build
docker save crm-web:latest -o crm-web.tar
```

2. Copia a la PC de intranet: `crm-web.tar` + `docker-compose.yml` (y opcional `docs/`).

3. En la PC de intranet (ejemplo IP del equipo `10.0.17.50`):

```
docker load -i crm-web.tar
# Windows PowerShell — IP/hostname con el que abren el navegador:
$env:PUBLIC_HOST="10.0.17.50"
$env:P_SERVIDOR="10.0.17.94"
docker compose up -d
```

4. Abrir **`https://10.0.17.50:4200`** (aceptar el aviso del certificado autofirmado).  
   En la misma PC también vale **`https://localhost:4200`** o `http://localhost:4201`.

### Azure (obligatorio si entran por IP)

Registrar como **SPA** el redirect exacto, p. ej.:

`https://10.0.17.50:4200`

(sin slash final). Si cambia la IP, hay que registrar la nueva URI.

## Variables

| Variable | Default | Uso |
| --- | --- | --- |
| `P_SERVIDOR` | `10.0.17.94` | IP de la API (puerto 8091). |
| `PUBLIC_HOST` | `localhost` | IP/hostname del navegador → SAN del certificado TLS. |
| `API_UPSTREAM` | `http://${P_SERVIDOR}:8091` | Override completo del backend. |

Puertos publicados: **4200 → HTTPS (443)**, **4201 → HTTP (80)**.

## Error `crypto` / `crypto_nonexistent`

Causa: abrieron `http://IP:…` (no es contexto seguro).  
Solucion: `https://IP:4200` + `PUBLIC_HOST` = esa IP + URI en Azure.

## Error tipico: pub get exit 69

Sin acceso a pub.dev. Usar `docker load -i crm-web.tar`, no `--build`.
