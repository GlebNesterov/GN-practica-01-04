# Práctica 1.4 — HTTPS con certificado autofirmado en Apache

## Descripción
Despliegue de Apache con HTTPS en EC2 (Ubuntu LTS), automatizado con dos scripts.

## Pasos realizados en AWS
1. Instancia EC2 (Ubuntu Server LTS, t2.micro) — captura
2. Security Group: TCP 22, 80 y 443 — captura
3. Par de claves: vockey / labsuser
4. IP elástica asociada — captura
5. Repositorio clonado en la instancia

## Scripts
### install_apache.sh
(Qué hace: comprueba con dpkg -s, instala sin preguntas, habilita y arranca el servicio.)

### setup_selfsigned_certificate.sh
(Qué hace cada bloque: comprobación de Apache, lectura del .env, openssl con SAN,
copia de plantillas con sed, a2enmod/a2ensite, configtest antes de reiniciar.)

## Plantillas conf/
(Qué hace cada virtual host y la regla de redirección 301.)

## Variables (.env.example)
(Qué significa cada variable. El .env real no se sube.)

## Evidencias
### 1. Instalación de Apache
![prueba1](capturas/prueba1.png)
### 2. Reejecución del script
...
### 9. Navegador
...

## Seguridad
La clave privada y el .env no se suben al repositorio (.gitignore).
