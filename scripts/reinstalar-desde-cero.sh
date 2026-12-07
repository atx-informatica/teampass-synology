#!/bin/sh
# ATENCIÓN: BORRA la base de datos y la configuración de TeamPass.
# Solo si no hay datos que conservar. Detén antes el proyecto en Container Manager
# y, al terminar, Proyecto -> Acción -> Compilar.
VOLUMEN="volume1"

cd "/$VOLUMEN/docker/teampass" || exit 1
for d in db sk files upload config secrets; do
  rm -rf "$d"
  mkdir "$d"
done
chown 999:999 db
chmod 700 db
echo "Carpetas vaciadas. Compila el proyecto de nuevo."
