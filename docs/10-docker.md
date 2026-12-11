# Docker (web)

Imagen = Flutter web compilado + nginx. App en **http://localhost:4200**.
nginx reenvia `/sistematica/*` a la API (mismo origen, sin CORS).

## Intranet (recomendado en la PC de trabajo)

`flutter pub get` dentro de Docker necesita internet a **pub.dev**. Si falla con
**exit code 69**, es firewall/proxy: no compiles ahi.

1. En una PC **con internet** (o pide el archivo a quien ya construyo):

```
docker compose -f docker-compose.yml -f docker-compose.build.yml build
docker save crm-web:latest -o crm-web.tar
```

2. Copia `crm-web.tar` + el repo (o al menos `docker-compose.yml` y `docs/`) a la PC de intranet.

3. En la PC de intranet:

```
docker load -i crm-web.tar
docker compose up -d
```

4. Abre **http://localhost:4200** (siempre `localhost`, no la IP del equipo).

Si la API esta en otra IP:

```
# Windows PowerShell
$env:P_SERVIDOR="10.0.17.94"
docker compose up -d
```

O crea un `.env` junto al compose:

```
P_SERVIDOR=10.0.17.94
```

## Con internet (compilar en la misma PC)

```
docker compose -f docker-compose.yml -f docker-compose.build.yml up -d --build
```

La primera vez descarga la imagen de Flutter (varios GB) y corre `pub get` + build.

Si hay **proxy corporativo**:

```
$env:HTTP_PROXY="http://usuario:clave@proxy:8080"
$env:HTTPS_PROXY=$env:HTTP_PROXY
docker compose -f docker-compose.yml -f docker-compose.build.yml up -d --build
```

## Solo nginx + carpeta web ya compilada

Si ya tienes `apps/crm_app/build/web` (de un `flutter build web`):

```
mkdir deploy
# Windows:
xcopy /E /I /Y apps\crm_app\build\web deploy\web
docker build -f Dockerfile.runtime -t crm-web .
docker compose up -d
```

## Variables

| Variable | Donde | Default | Uso |
| --- | --- | --- | --- |
| `P_SERVIDOR` | entorno o `.env` | `10.0.17.94` | IP de la API (puerto 8091). Sin reconstruir. |
| `API_UPSTREAM` | `environment` | `http://${P_SERVIDOR}:8091` | URL completa si cambia el puerto. |
| `API_BASE` | build arg | `/sistematica` | Horneado en el JS; cambiar exige rebuild. |
| `AUTH_MODE` | build arg | `entra` | Login Microsoft real. Rebuild. |
| `HTTP_PROXY` / `HTTPS_PROXY` | build | vacio | Proxy para `pub get` / descarga de imagenes. |

## Verificar

- `http://localhost:4200/healthz` → `ok`
- `http://localhost:4200/sistematica/dim-oficiales` → respuesta de la API

## Login Microsoft (`AUTH_MODE=entra`)

Abrir siempre como `http://localhost:4200` (URI registrada en Azure).
La API debe aceptar el JWT y el correo debe existir en `dim-oficiales`.

## Error tipico: pub get exit 69

```
Failed to update packages. / pub failed / exit code: 69
```

Causa: el contenedor no alcanza `pub.dev` (ni a veces `storage.googleapis.com`).
Solucion: usar `docker load -i crm-web.tar` (seccion Intranet), no `--build`.
