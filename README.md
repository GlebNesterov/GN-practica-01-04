# Práctica 1.4 — HTTPS con certificado autofirmado en Apache

**Módulo:** Despliegue de Aplicaciones Web · DAW2 · Curso 26-27
**Alumno:** Gleb Nesterov

## Índice

1. [Descripción](#1-descripción)
2. [Estructura del repositorio](#2-estructura-del-repositorio)
3. [Preparación: AWS y repositorio](#3-preparación-aws-y-repositorio)
4. [Proceso manual paso a paso](#4-proceso-manual-paso-a-paso)
5. [Explicación de los scripts](#5-explicación-de-los-scripts)
6. [Despliegue automatizado en una instancia nueva](#6-despliegue-automatizado-en-una-instancia-nueva)
7. [Evidencias de verificación](#7-evidencias-de-verificación)
8. [Seguridad](#8-seguridad)

---

## 1. Descripción

Despliegue de un servidor web **Apache** con **HTTPS** en una instancia **EC2** de AWS (Ubuntu Server LTS), con un certificado **autofirmado** y todo el proceso automatizado mediante dos scripts:

- `install_apache.sh`: instala Apache de forma desatendida y es idempotente.
- `setup_selfsigned_certificate.sh`: crea el certificado con `subjectAltName`, configura los virtual hosts y activa HTTPS con redirección desde HTTP.

| Elemento | Valor |
|---|---|
| Dominio de pruebas | `practica-https.test` |
| IP elástica | `100.49.206.155` |
| Servidor | Apache 2.4 sobre Ubuntu Server LTS |
| Tipo de instancia | `t2.micro` / `t3.micro` |
| Puertos abiertos | TCP 22 (SSH), 80 (HTTP) y 443 (HTTPS) |

El dominio `.test` está reservado para pruebas y no entra en conflicto con mDNS, como sí puede ocurrir con `.local`.

## 2. Estructura del repositorio

```
.
├── README.md
├── .gitignore
├── capturas/                          # evidencias (imágenes)
├── conf/
│   ├── 000-default.conf               # virtual host HTTP con redirección
│   └── practica-https-ssl.conf        # virtual host HTTPS
└── scripts/
    ├── .env.example                   # variables de ejemplo
    ├── install_apache.sh
    └── setup_selfsigned_certificate.sh
```

El archivo `scripts/.env` real **no se sube** al repositorio: está en `.gitignore`. Tampoco se sube ninguna clave privada (`*.key`).

## 3. Preparación: AWS y repositorio

### 3.1 Instancia, Security Group y clave

- Instancia EC2 con la AMI oficial de **Ubuntu Server LTS** (sección *Quick Start*), tipo `t2.micro`/`t3.micro`.
- Par de claves de AWS Academy (`labsuser.pem`) para conectar por SSH.
- Security Group con entrada para **SSH (22)**, **HTTP (80)** y **HTTPS (443)**:

![Reglas de entrada del Security Group](capturas/00_security_group.png)

### 3.2 IP elástica

Creo una IP elástica y la asocio a la instancia:

![Asociar la IP elástica a la instancia](capturas/01_asociar_ip_elastica.png)

Compruebo que se ha asociado (aparece en *Elastic IP addresses*):

![IP elástica asociada](capturas/02_ip_elastica_asociada.png)

### 3.3 Repositorio y scripts en local

Clono el repositorio en mi máquina local con GitHub Desktop:

![Repositorio clonado en local](capturas/03_clonar_repo_local.png)

Creo el script de instalación de Apache:

![Creación de install_apache.sh](capturas/04_crear_install_apache.png)

Compruebo con `git status` que ya aparecen `.gitignore` y `scripts/`:

![git status](capturas/05_git_status.png)

### 3.4 Repositorio en la instancia

Clono el repositorio en la instancia y doy permisos de ejecución a los scripts:

```bash
git clone https://github.com/GlebNesterov/practica-01-04.git
cd practica-01-04
chmod +x scripts/*.sh
```

![Clonado del repositorio en la instancia](capturas/06_clonar_en_instancia.png)

![Permisos de ejecución](capturas/07_permisos_scripts.png)

## 4. Proceso manual paso a paso

Antes de automatizar, hice cada paso a mano para entender qué hace cada comando.

### 4.1 Instalar Apache

```bash
sudo ./scripts/install_apache.sh
```

![Instalación de Apache](capturas/08_instalar_apache.png)

Compruebo que el servicio está activo y habilitado:

```bash
systemctl status apache2
```

![Apache activo](capturas/09_apache_activo.png)

### 4.2 Crear la clave privada y el certificado autofirmado

```bash
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \\
  -keyout /etc/ssl/private/apache-selfsigned.key \\
  -out /etc/ssl/certs/apache-selfsigned.crt \\
  -subj "/C=ES/ST=Cantabria/L=Torrelavega/O=IES Ejemplo/OU=Informatica/CN=practica-https.test/emailAddress=admin@example.com" \\
  -addext "subjectAltName=DNS:practica-https.test,IP:100.49.206.155"
```

![Creación del certificado](capturas/10_crear_certificado.png)

### 4.3 Consultar el certificado

```bash
openssl x509 -in /etc/ssl/certs/apache-selfsigned.crt -noout -subject -dates -ext subjectAltName
```

Se ven los datos del sujeto, la validez de 365 días y el dominio y la IP en el SAN:

![Comprobación del certificado](capturas/11_comprobar_certificado.png)

### 4.4 Virtual host HTTPS

Creo un archivo propio, `practica-https-ssl.conf`, en lugar de sobrescribir `default-ssl.conf`, y compruebo su contenido:

```bash
sudo tee /etc/apache2/sites-available/practica-https-ssl.conf
cat /etc/apache2/sites-available/practica-https-ssl.conf
```

![Virtual host HTTPS](capturas/12_vhost_https.png)

### 4.5 Virtual host HTTP con redirección a HTTPS

Sobrescribo `000-default.conf` para redirigir todo el tráfico a HTTPS:

```bash
sudo tee /etc/apache2/sites-available/000-default.conf
cat /etc/apache2/sites-available/000-default.conf
```

![Virtual host HTTP con redirección](capturas/13_vhost_http_redireccion.png)

### 4.6 Habilitar módulos y sitio, comprobar y reiniciar

```bash
sudo a2enmod ssl rewrite
sudo a2ensite practica-https-ssl.conf
sudo apache2ctl configtest
sudo systemctl restart apache2
sudo ss -tlnp | grep apache2
```

`configtest` devuelve `Syntax OK` y Apache escucha en los puertos 80 y 443:

![Módulos, sitio, configtest y puertos](capturas/14_modulos_sitio_configtest_puertos.png)

### 4.7 Puerto 443 y resolución del dominio

El Security Group ya permite el puerto 443 (ver [3.1](#31-instancia-security-group-y-clave)).

Como `practica-https.test` no existe en DNS, añado esta línea al archivo `hosts` de mi equipo:

```
100.49.206.155   practica-https.test
```

```bash
sudo nano /etc/hosts
```

![Archivo hosts](capturas/15_hosts_mac.png)

## 5. Explicación de los scripts

### 5.1 `scripts/install_apache.sh`

```bash
#!/bin/bash
set -euo pipefail

if dpkg -s apache2 >/dev/null 2>&1; then
    echo "Apache ya está instalado."
    exit 0
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y apache2

systemctl enable apache2
systemctl start apache2
echo "Apache instalado y en marcha."
```

| Parte | Qué hace |
|---|---|
| `set -euo pipefail` | El script se detiene ante cualquier error, variable sin definir o fallo en una tubería |
| `dpkg -s apache2` | Comprueba si el paquete ya está instalado; si lo está, muestra un mensaje y termina sin hacer nada (el script es **idempotente**) |
| `DEBIAN_FRONTEND=noninteractive` y `-y` | Evitan cualquier pregunta al usuario durante la instalación |
| `apt-get install -y apache2` | Instala Apache. Los módulos `ssl` y `rewrite` ya vienen incluidos en el paquete |
| `systemctl enable` / `start` | Deja el servicio habilitado en el arranque y en marcha |

### 5.2 `scripts/.env.example`

Contiene todas las variables con valores de ejemplo. El `.env` real se crea copiando este archivo y editándolo; **no se sube** al repositorio.

| Variable | Significado |
|---|---|
| `CERT_C`, `CERT_ST`, `CERT_L`, `CERT_O`, `CERT_OU`, `CERT_EMAIL` | Datos del sujeto del certificado (país, provincia, localidad, organización, unidad y correo) |
| `DOMAIN` | Dominio para el que vale el certificado (`practica-https.test`) |
| `ELASTIC_IP` | IP elástica de la instancia; se incluye en el SAN |
| `CERT_DAYS` | Días de validez del certificado |
| `KEY_FILE` | Ruta de la clave privada |
| `CERT_FILE` | Ruta del certificado |

### 5.3 `conf/` (plantillas de los virtual hosts)

Las plantillas usan el marcador `__DOMINIO__`, que el script sustituye por el valor de `DOMAIN`.

- **`practica-https-ssl.conf`**: virtual host del puerto 443 con `SSLEngine on`, la ruta del certificado y de la clave, y logs propios.
- **`000-default.conf`**: virtual host del puerto 80. La regla `RewriteRule ^ https://%{HTTP_HOST}%{REQUEST_URI} [L,R=301]` redirige cualquier URL a la misma dirección con `https://`, conservando el host y la ruta. `R=301` indica redirección permanente y `L` detiene el procesado de reglas.

### 5.4 `scripts/setup_selfsigned_certificate.sh`

| Bloque | Qué hace |
|---|---|
| 1. Comprobación | Verifica con `dpkg -s apache2` que Apache está instalado; si no, se detiene e indica que hay que ejecutar antes `install_apache.sh` |
| 2. Variables | Carga todas las variables de `scripts/.env` (`set -a` / `source` / `set +a`); si el archivo no existe, se detiene |
| 3. Certificado | Con `openssl req -x509 -nodes` crea la clave privada y el certificado autofirmado, con la extensión `subjectAltName` que incluye el dominio y la IP elástica. Después restringe los permisos de la clave (`chmod 600`) |
| 4. Plantillas | Copia los archivos de `conf/` a `/etc/apache2/sites-available/` y sustituye `__DOMINIO__` por el dominio con `sed` |
| 5. Habilitación | Activa los módulos `ssl` y `rewrite` y el sitio HTTPS con `a2enmod` y `a2ensite` |
| 6. Validación | Ejecuta `apache2ctl configtest` antes de reiniciar; si falla, el script se detiene y **no** reinicia Apache |

## 6. Despliegue automatizado en una instancia nueva

Para demostrar la instalación completa, creo una **instancia nueva** (Ubuntu limpio) y le reasigno la IP elástica.

```bash
git clone https://github.com/GlebNesterov/practica-01-04.git
cd practica-01-04
cp scripts/.env.example scripts/.env
nano scripts/.env          # ELASTIC_IP=100.49.206.155
chmod +x scripts/*.sh
sudo ./scripts/install_apache.sh
sudo ./scripts/setup_selfsigned_certificate.sh
```

Clono el repositorio:

![Clonado en la instancia nueva](capturas/22_nueva_clonar_repo.png)

El script termina con el mensaje `HTTPS configurado para practica-https.test`:

![Ejecución de setup_selfsigned_certificate.sh](capturas/26_nueva_setup_certificado.png)

## 7. Evidencias de verificación

### Prueba 1 — Instalación de Apache

Comando: `sudo ./scripts/install_apache.sh` y después `systemctl status apache2`.
Resultado: instalación sin preguntas y servicio `active (running)` y `enabled`.

![Instalación en instancia nueva](capturas/23_nueva_install_apache.png)

![Estado del servicio](capturas/24_nueva_status_apache.png)

### Prueba 2 — Reejecución del script de instalación

Comando: `sudo ./scripts/install_apache.sh` por segunda vez.
Resultado: mensaje `Apache ya está instalado.` sin volver a instalar nada.

![Reejecución del script](capturas/25_nueva_reejecucion_install.png)

### Prueba 3 — Sujeto, validez y SAN del certificado

Comando: `openssl x509 -in /etc/ssl/certs/apache-selfsigned.crt -noout -subject -dates -ext subjectAltName`.
Resultado: datos del `.env`, 365 días de validez, y el dominio y la IP en el SAN.

### Prueba 4 — Sintaxis de Apache

Comando: `sudo apache2ctl configtest`.
Resultado: `Syntax OK`.

### Prueba 5 — Puertos a la escucha

Comando: `sudo ss -tlnp | grep apache2`.
Resultado: Apache escucha en los puertos 80 y 443.

Las pruebas 3, 4 y 5 se ejecutan en la instancia nueva:

![Pruebas 3, 4 y 5](capturas/27_nueva_verificaciones.png)

### Prueba 6 — Redirección HTTP → HTTPS

Comando (desde mi equipo): `curl -I http://practica-https.test`.
Resultado: `HTTP/1.1 301 Moved Permanently` y cabecera `Location: https://practica-https.test/`.

![Redirección 301](capturas/16_curl_redireccion_301.png)

### Prueba 7 — Respuesta HTTPS

Comando (desde mi equipo): `curl -kI https://practica-https.test`.
Resultado: `HTTP/1.1 200 OK`. La opción `-k` hace que `curl` acepte el certificado aunque no sea de confianza.

![Respuesta HTTPS](capturas/17_curl_https_200.png)

### Prueba 8 — Negociación TLS

Comando: `openssl s_client -connect practica-https.test:443 -servername practica-https.test < /dev/null`.
Resultado: se muestra el certificado presentado, con el aviso `self signed certificate` esperable en un certificado autofirmado.

![Negociación TLS](capturas/18_openssl_s_client.png)

### Prueba 9 — Navegador

Acceso a `https://practica-https.test`. El navegador muestra el aviso de CA no confiable (esperable en un certificado autofirmado) y, tras aceptarlo, se ve la web.

Con el dominio:

![Navegador con el dominio](capturas/20_navegador_dominio.png)

Con la IP elástica:

![Navegador con la IP](capturas/19_navegador_ip.png)

Detalles del certificado (dominio, organización y validez):

![Detalles del certificado](capturas/21_detalles_certificado.png)

Comprobación final en la instancia nueva, desde el navegador de mi máquina local:

![Navegador con la instancia nueva](capturas/28_nueva_navegador.png)

## 8. Seguridad

- La **clave privada** (`/etc/ssl/private/apache-selfsigned.key`) permanece en el servidor, con permisos `600`, y no se sube al repositorio.
- El archivo **`.env`** real no se sube: está incluido en `.gitignore`.
- No se incluyen contraseñas ni *tokens* en ningún archivo del repositorio.
- El navegador muestra un aviso de seguridad porque el certificado está autofirmado y ninguna CA lo respalda. El cifrado es igual de fuerte; solo falta la confianza. Este tipo de certificado es adecuado para pruebas, entornos internos y docencia, no para sitios públicos en producción.
