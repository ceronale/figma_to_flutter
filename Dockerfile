# syntax=docker/dockerfile:1
# CRM web (Flutter) -> nginx. Build desde la raiz del repo.
# Requiere salida a internet (pub.dev + storage.googleapis.com) o proxy.
# En intranet sin eso: usa crm-web.tar + docker-compose.yml (docs/10-docker.md).
#
#   docker compose -f docker-compose.yml -f docker-compose.build.yml build

ARG FLUTTER_VERSION=stable

# ---------- build ----------
FROM ghcr.io/cirruslabs/flutter:${FLUTTER_VERSION} AS build

# Proxy corporativo (opcional). Ejemplo:
#   docker build --build-arg HTTP_PROXY=http://proxy:8080 --build-arg HTTPS_PROXY=http://proxy:8080 .
ARG HTTP_PROXY=
ARG HTTPS_PROXY=
ENV HTTP_PROXY=${HTTP_PROXY} \
    HTTPS_PROXY=${HTTPS_PROXY} \
    http_proxy=${HTTP_PROXY} \
    https_proxy=${HTTPS_PROXY}

ARG API_BASE=/sistematica
ARG AUTH_MODE=entra
ARG EXTRA_DART_DEFINES=""

WORKDIR /src
COPY packages ./packages
COPY apps/crm_app ./apps/crm_app

WORKDIR /src/apps/crm_app
RUN flutter config --no-analytics >/dev/null 2>&1 || true \
 && flutter pub get \
 || (echo "" \
     && echo "ERROR: flutter pub get fallo (exit 69 = sin acceso a pub.dev)." \
     && echo "En intranet: no compiles aqui. Usa la imagen preconstruida:" \
     && echo "  docker load -i crm-web.tar && docker compose up -d" \
     && echo "Si hay proxy: HTTP_PROXY / HTTPS_PROXY en el build." \
     && echo "Ver docs/10-docker.md" \
     && exit 1) \
 && flutter build web --release \
      --dart-define=API_BASE=${API_BASE} \
      --dart-define=AUTH_MODE=${AUTH_MODE} \
      ${EXTRA_DART_DEFINES}

# ---------- runtime ----------
FROM nginx:1.27-alpine

ENV API_UPSTREAM=http://10.0.17.94:8091 \
    PUBLIC_HOST=localhost

RUN apk add --no-cache openssl \
 && mkdir -p /etc/nginx/certs

COPY docker/nginx.conf.template /etc/nginx/templates/default.conf.template
COPY docker/40-generate-certs.sh /docker-entrypoint.d/40-generate-certs.sh
RUN chmod +x /docker-entrypoint.d/40-generate-certs.sh

COPY --from=build /src/apps/crm_app/build/web /usr/share/nginx/html

EXPOSE 80 443
HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO- http://127.0.0.1/healthz || exit 1
