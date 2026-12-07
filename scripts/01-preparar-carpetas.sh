#!/bin/sh
# Crea las carpetas de TeamPass y quita los permisos ACL de DSM.
# Ejecutar como root (Programador de tareas o SSH con sudo -i).
VOLUMEN="volume1"   # volume1 o volume2, donde está la carpeta compartida docker

BASE="/$VOLUMEN/docker/teampass"
mkdir -p "$BASE"
cd "$BASE" || exit 1
for d in db sk files upload config secrets; do
  mkdir -p "$d"
  synoacltool -del "$d"
done
chown 999:999 db   # UID del usuario de MariaDB
chmod 700 db
echo "Carpetas listas en $BASE"
