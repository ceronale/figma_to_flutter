# Docker (web)

Imagen = Flutter web compilado + nginx. La app queda en **http://localhost:4200** y nginx reenvia `/sistematica/*` a la API (mismo origen, sin CORS).

## Levantar

```
docker compose up -d --build
```

La primera vez descarga la imagen de Flutter (varios GB) y compila (~2 min).

## Variables

| Variable | Donde | Default | Uso |
| --- | --- | --- | --- |
| `P_SERVIDOR` | entorno o `.env` junto al compose | `10.0.17.94` | IP del servidor de la API (puerto 8091). Se aplica al reiniciar, sin reconstruir. |
| `API_UPSTREAM` | `environment` del servicio | `http://${P_SERVIDOR}:8091` | URL completa si el puerto/host cambia. |
| `API_BASE` | `build.args` | `/sistematica` | Se hornea en el JS: cambiarla exige `--build`. |
| `AUTH_MODE` | entorno o `.env` (build arg) | `demo` | `demo` (entra como Ana sin validar), `entra` (login Microsoft real), `api`, `off`. Exige `--build`: `AUTH_MODE=entra docker compose up -d --build`. |
| `EXTRA_DART_DEFINES` | `build.args` | vacio | Otros `--dart-define` (p. ej. `ENTRA_*`). |

## Verificar

- `http://localhost:4200/healthz` responde `ok`.
- `http://localhost:4200/sistematica/dim-oficiales` debe responder la API (si no: red/firewall hacia `P_SERVIDOR`).

## Login Microsoft (`AUTH_MODE=entra`)

La redirect URI SPA registrada es `http://localhost:4200`: abrir siempre como `localhost`, no por IP. Si se publica con otro host, hay que registrarlo en Azure.