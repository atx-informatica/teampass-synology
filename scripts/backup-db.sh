#!/bin/sh
# Volcado diario de la base de datos de TeamPass.
# Programador de tareas -> Tarea programada -> Script definido por el usuario, usuario root, diaria.
VOLUMEN="volume1"
DESTINO="/$VOLUMEN/docker/teampass/files"
DIAS=30   # cuántos días de volcados conservar

/usr/local/bin/docker exec teampass-db \
  sh -c 'mariadb-dump -u root -p"$MARIADB_ROOT_PASSWORD" teampass' \
  > "$DESTINO/backup_$(date +%F).sql"

find "$DESTINO" -name 'backup_*.sql' -mtime +$DIAS -delete
