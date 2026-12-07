#!/bin/sh
# Limpia contenedores "fantasma" o con prefijo raro (p. ej. 26ee7030df4b_teampass-db)
# cuando Container Manager se queda a medias al recrear el proyecto.
# Después, reinicia Container Manager desde el Centro de paquetes.
VOLUMEN="volume1"

cd "/$VOLUMEN/docker/teampass" || exit 1
/usr/local/bin/docker compose -p teampass down --remove-orphans
/usr/local/bin/docker ps -a -q --filter "name=teampass" | xargs -r /usr/local/bin/docker rm -f
/usr/local/bin/docker network rm teampass_teampass
