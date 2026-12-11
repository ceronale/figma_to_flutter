#!/bin/sh
# Genera certificado autofirmado para HTTPS (MSAL exige contexto seguro:
# https:// o localhost). Sin esto, abrir por IP en http:// falla con crypto_nonexistent.
set -e
CERT_DIR=/etc/nginx/certs
mkdir -p "$CERT_DIR"

if [ -f "$CERT_DIR/cert.pem" ] && [ -f "$CERT_DIR/key.pem" ]; then
  exit 0
fi

HOST="${PUBLIC_HOST:-localhost}"
# SAN: localhost + host (DNS o IP)
SAN="DNS:localhost,IP:127.0.0.1"
case "$HOST" in
  localhost|127.0.0.1) ;;
  *[a-zA-Z]*) SAN="$SAN,DNS:$HOST" ;;
  *) SAN="$SAN,IP:$HOST" ;;
esac

echo "Generando certificado TLS autofirmado (CN=$HOST SAN=$SAN)..."
openssl req -x509 -nodes -days 825 -newkey rsa:2048 \
  -keyout "$CERT_DIR/key.pem" \
  -out "$CERT_DIR/cert.pem" \
  -subj "/CN=$HOST" \
  -addext "subjectAltName=$SAN"
chmod 640 "$CERT_DIR/key.pem" "$CERT_DIR/cert.pem"
