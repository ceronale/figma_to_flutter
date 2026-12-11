# syntax=docker/dockerfile:1
# CRM web (Flutter) -> nginx. Build desde la raiz del repo:
#   docker build -t crm-web .
# Ver docs/10-docker.md

ARG FLUTTER_VERSION=stable

# ---------- build ----------
FROM ghcr.io/cirruslabs/flutter:${FLUTTER_VERSION} AS build

# Se hornean en el JS en tiempo de build (--dart-define). Para cambiarlos hay que reconstruir.
ARG API_BASE=/sistematica
ARG AUTH_MODE=entra
# Extras opcionales, p. ej. "--dart-define=ENTRA_CLIENT_ID=... --dart-define=ENTRA_TENANT_ID=..."
ARG EXTRA_DART_DEFINES=""

WORKDIR /src
COPY packages ./packages
COPY apps/crm_app ./apps/crm_app

WORKDIR /src/apps/crm_app
RUN flutter config --no-analytics >/dev/null 2>&1 || true \
 && flutter pub get \
 && flutter build web --release \
      --dart-define=API_BASE=${API_BASE} \
      --dart-define=AUTH_MODE=${AUTH_MODE} \
      ${EXTRA_DART_DEFINES}

# ---------- runtime ----------
FROM nginx:1.27-alpine

# Backend al que nginx reenvia /sistematica/* (misma URL, sin CORS).
ENV API_UPSTREAM=http://10.0.17.94:8091

COPY docker/nginx.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /src/apps/crm_app/build/web /usr/share/nginx/html

EXPOSE 80
HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO- http://127.0.0.1/healthz || exit 1