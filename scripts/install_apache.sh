#!/bin/bash

if dpkg -s apache2 >/dev/null 2>&1; then
    echo "Apache ya está instalado."
    exit 0
else
    echo "Error al instalar apache"
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y apache2

systemctl enable apache2
systemctl start apache2
echo "Apache instalado y en marcha."
