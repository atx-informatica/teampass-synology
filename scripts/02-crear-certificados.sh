#!/bin/sh
# Crea una CA propia y un certificado para el nombre interno de TeamPass.
# Ejecutar como root (Programador de tareas o SSH con sudo -i).
# Cambia estos valores antes de ejecutarlo:
VOLUMEN="volume1"
NOMBRE="teampass.empresa.lan"   # el mismo que TEAMPASS_URL, sin https ni puerto
ORG="Mi Empresa"
NOMBRE_CA="Mi Empresa CA interna"

set -e
DIR="/$VOLUMEN/docker/certs-teampass"
mkdir -p "$DIR"
cd "$DIR"

openssl req -x509 -newkey rsa:4096 -sha256 -days 3650 -nodes -keyout ca.key -out ca.crt \
  -subj "/C=ES/O=$ORG/CN=$NOMBRE_CA"
openssl req -newkey rsa:2048 -nodes -keyout teampass.key -out teampass.csr \
  -subj "/C=ES/O=$ORG/CN=$NOMBRE"
printf "subjectAltName=DNS:%s\nbasicConstraints=CA:FALSE\nkeyUsage=digitalSignature,keyEncipherment\nextendedKeyUsage=serverAuth\n" "$NOMBRE" > ext.cnf
openssl x509 -req -in teampass.csr -CA ca.crt -CAkey ca.key -CAcreateserial \
  -out teampass.crt -days 825 -sha256 -extfile ext.cnf
chmod 644 ./*

echo ""
echo "Listo en $DIR"
echo "Importa teampass.key + teampass.crt (+ ca.crt como intermedio) en DSM."
echo "Instala ca.crt en cada PC. Guarda ca.key en un sitio seguro y borra esta carpeta."
