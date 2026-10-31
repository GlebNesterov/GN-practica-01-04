#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"

# 1. Comprobar que Apache está instalado
if ! dpkg -s apache2 >/dev/null 2>&1; then
    echo "Apache no está instalado. Ejecuta antes ./scripts/install_apache.sh" >&2
    exit 1
fi

# 2. Leer las variables del .env
if [ ! -f "$SCRIPT_DIR/.env" ]; then
    echo "Falta scripts/.env (copia .env.example a .env y edítalo)." >&2
    exit 1
fi
set -a
source "$SCRIPT_DIR/.env"
set +a

# 3. Crear clave privada y certificado autofirmado con SAN
openssl req -x509 -nodes -days "$CERT_DAYS" -newkey rsa:2048 \
  -keyout "$KEY_FILE" \
  -out "$CERT_FILE" \
  -subj "/C=$CERT_C/ST=$CERT_ST/L=$CERT_L/O=$CERT_O/OU=$CERT_OU/CN=$DOMAIN/emailAddress=$CERT_EMAIL" \
  -addext "subjectAltName=DNS:$DOMAIN,IP:$ELASTIC_IP"
chmod 600 "$KEY_FILE"

# 4. Copiar las plantillas y sustituir el dominio
for f in 000-default.conf practica-https-ssl.conf; do
    cp "$REPO_DIR/conf/$f" "/etc/apache2/sites-available/$f"
    sed -i "s/__DOMINIO__/$DOMAIN/g" "/etc/apache2/sites-available/$f"
done

# 5. Habilitar módulos y sitio HTTPS
a2enmod ssl rewrite
a2ensite practica-https-ssl.conf

# 6. Comprobar la configuración antes de reiniciar
if ! apache2ctl configtest; then
    echo "Error en la configuración de Apache. No se reinicia." >&2
    exit 1
fi
systemctl restart apache2
echo "HTTPS configurado para $DOMAIN"
