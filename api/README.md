# API (artefactos)

| Archivo | Contenido |
|---------|-----------|
| `sistematica.tar.gz` | Spring Boot CRM `sistematica` (código + Docker) |
| `docker-azure-sql.tar` | Compose/init SQL seed opcional |

**Documentación y plan Flutter:** [`docs/api/sistematica.md`](../docs/api/sistematica.md) · [`docs/api/plan-mapeo-flutter.md`](../docs/api/plan-mapeo-flutter.md) · [`docs/api/openapi.yaml`](../docs/api/openapi.yaml)

Extraer solo en local (ignorado por git):

```powershell
mkdir api\_extract -Force
tar -xzf api\sistematica.tar.gz -C api\_extract
tar -xf api\docker-azure-sql.tar -C api\_extract
```

No versionar `.env` del extract.
