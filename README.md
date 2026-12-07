# TeamPass en Synology (solo red interna)

Guía y archivos para instalar [TeamPass](https://teampass.net) (gestor de contraseñas para equipos) en una NAS Synology con **Container Manager**, accesible **solo desde la red local y la VPN**, con HTTPS y certificado de una CA propia.

Probado en una Synology DS1525+ con TeamPass 3.2.3 y MariaDB 11.4.

> Hecho por [ATX Informática](https://www.atx-informatica.com) · 25 años aportando soluciones

## Cómo queda montado

- Dos contenedores (aplicación y MariaDB) en un proyecto de Container Manager.
- El contenedor solo escucha en `127.0.0.1:8095`: no es accesible desde la red directamente.
- El acceso es por HTTPS a través del **proxy inverso de DSM** en el puerto **8443**.
- El firewall de DSM solo deja entrar al 8443 desde la red de la oficina y la VPN.
- **No se publica en Internet.** Para usarlo desde fuera, primero se conecta la VPN.

## Contenido

- `docker-compose.yml`: proyecto de Container Manager (plantilla).
- `scripts/01-preparar-carpetas.sh`: crea las carpetas y quita los permisos ACL.
- `scripts/02-crear-certificados.sh`: crea la CA propia y el certificado.
- `scripts/backup-db.sh`: volcado diario de la base de datos.
- `scripts/limpiar-contenedores.sh`: arregla contenedores «fantasma».
- `scripts/reinstalar-desde-cero.sh`: borra todo para volver a empezar.

## Datos que necesitas antes de empezar

- IP fija de la NAS (en esta guía, `192.168.1.100`) y la subred de la oficina (`192.168.1.0/24`).
- Un nombre interno para TeamPass, por ejemplo `teampass.empresa.lan`, con una entrada DNS en tu router que apunte a la IP de la NAS.
- La subred de la VPN, si tienes una.

## Reglas importantes

- **Contraseña de la base de datos:** solo letras y números (como mucho `-` o `_`), unos 32 caracteres. El instalador de TeamPass altera `& < > " '` y la conexión falla con «Acceso denegado».
- **Contraseña del administrador:** tampoco puede llevar `& < > " '`. Debe tener mayúsculas, minúsculas, números y algún símbolo de `! @ # % * - _ + = .`, y no puede contener «admin» ni el nombre o apellidos.
- En el `docker-compose.yml`, las contraseñas van entre comillas dobles y **sin `$`**.
- El usuario para entrar es **siempre `admin`**, aunque en el asistente pongas nombre, apellidos y correo.
- **Cómo ejecutar los scripts como root sin SSH:** Panel de control → Programador de tareas → Crear → Tarea activada → Script definido por el usuario. Usuario `root`, evento Arranque, desmarcar «Habilitado», pegar el script, Aceptar, **Ejecutar** y después eliminar la tarea.

## 1. Crear las carpetas y quitar los permisos ACL

Las carpetas creadas con File Station heredan los permisos ACL de DSM, que impiden escribir a los contenedores (MariaDB da «Permission denied»).

Ejecuta `scripts/01-preparar-carpetas.sh` como root. La carpeta `db` queda a nombre del usuario de MariaDB (UID 999); las otras cinco las ajusta el contenedor de TeamPass al arrancar.

## 2. Crear el proyecto en Container Manager

1. Container Manager → Proyecto → Crear.
2. Nombre `teampass`, ruta `/docker/teampass`, origen «Crear docker-compose.yml» (o «Cargar» con el archivo).
3. Pega `docker-compose.yml` y cambia:
   - `CAMBIA_USER_LARGA` en los **dos** sitios por la misma contraseña;
   - `CAMBIA_ROOT_LARGA` por otra distinta;
   - `TEAMPASS_URL` por tu nombre interno.
4. En la pantalla de Web Station no marques nada. Pulsa Hecho y espera a que `teampass-app` y `teampass-db` estén en verde (la primera vez puede tardar unos minutos).

> MariaDB solo lee las contraseñas del compose la **primera vez** que arranca con la carpeta `db` vacía. Si las cambias después, tienes que vaciar la carpeta (ver «Reinstalar desde cero»).

## 3. Certificado para HTTPS

Algunas versiones de DSM no permiten crear certificados autofirmados, así que se generan con un script.

1. Edita los valores del principio de `scripts/02-crear-certificados.sh` y ejecútalo como root.
2. Con File Station, descarga de `docker/certs-teampass` los archivos `teampass.key`, `teampass.crt` y `ca.crt`.
3. Panel de control → Seguridad → Certificado → Añadir → Añadir un nuevo certificado → Importar certificado: clave privada `teampass.key`, certificado `teampass.crt`, certificado intermedio `ca.crt`.
4. Instala `ca.crt` en cada PC: doble clic → Instalar certificado → Equipo local → «Entidades de certificación raíz de confianza». En Firefox, impórtalo desde su propio almacén (Ajustes → Privacidad y seguridad → Certificados).
5. Al terminar: guarda `ca.key` en un sitio seguro (dentro del propio TeamPass, por ejemplo; hace falta para renovar el certificado en unos dos años), borra `teampass.key` del PC y borra la carpeta `docker/certs-teampass`.

## 4. Proxy inverso de DSM

Panel de control → Portal de inicio de sesión → Avanzado → Proxy inverso → Crear:

- Origen: HTTPS · nombre de host `teampass.empresa.lan` · puerto `8443`
- Destino: HTTP · `localhost` · puerto `8095`

Después, en Seguridad → Certificado → Configuración, asigna el certificado importado a la fila de `teampass.empresa.lan`. No cambies el de las demás filas.

> **No uses el puerto 443** si lo tienes reenviado a la NAS desde Internet (por ejemplo, para Nextcloud): TeamPass quedaría expuesto. Y **no reenvíes el 8443** en el router.

## 5. Firewall de DSM

DSM revisa las reglas de arriba abajo y aplica la primera que coincide.

Panel de control → Seguridad → Firewall → Habilitar firewall → Editar reglas → Todas las interfaces. Crea, en este orden:

1. Puertos personalizados, TCP, puerto `8443` · IP de origen: subred `192.168.1.0 / 255.255.255.0` · **Permitir**.
2. Igual, con la subred de la VPN · **Permitir**.
3. TCP `8443` · IP de origen: Todo · **Denegar**.

Abajo, en «Si no se cumple ninguna regla», deja **Permitir acceso** para no cortar DSM ni otros servicios. Aceptar y Aplicar.

## 6. Asistente de instalación

Abre `https://teampass.empresa.lan:8443/install/install.php`. En cada pantalla: rellena, pulsa Comenzar y, cuando salga en verde, Continuar.

1. Bienvenida.
2. Información de la instancia: ruta absoluta `/var/www/html/public` · URL `https://teampass.empresa.lan:8443` (corrígela si viene con `http` o `localhost`) · la ruta segura es automática.
3. Comprobación del servidor: los elementos «requerido» deben salir en verde; los «opcional» pueden salir en rojo.
4. Base de datos: anfitrión `db` · nombre `teampass` · acceso `teampass` · contraseña de `DB_PASSWORD` sin comillas · puerto `3306` · prefijo `teampass_`.
5. Administrador: nombre, apellidos, contraseña (dos veces) y correo.
6. Rellenar la base de datos: Comenzar y esperar al 100 %.
7. Tareas finales: todo en verde.
8. Fin: instalación completada.

Después, reinicia `teampass-app`. En su registro debe aparecer «TeamPass is already configured» y «Removing install directory». Entra en `https://teampass.empresa.lan:8443` con el usuario `admin`.

## 7. Ajustes después de instalar

- Ajustes → Opciones → Redes: modo de detección de IP **Proxy inverso / WAF**, y como proxy de confianza la puerta de enlace de la red `teampass_teampass` (Container Manager → Red; algo como `172.19.0.1`).
- Activa la **doble autenticación (TOTP) obligatoria** para todos, empezando por `admin`.
- Crea carpetas y roles antes que usuarios.
- Guarda la cuenta de recuperación **fuera de TeamPass**, por ejemplo en papel en un sitio seguro.
- Las tareas en segundo plano (cron) ya vienen incluidas en la imagen.

## 8. Copias de seguridad

- Incluye en Hyper Backup (a un disco USB u otro destino **fuera** de la NAS) la carpeta `docker/teampass` completa.
- Imprescindible: `secrets` y `db`. **Sin `secrets` la base de datos no sirve** para recuperar las contraseñas.
- Para un volcado diario consistente de la base de datos, programa `scripts/backup-db.sh` como tarea diaria de root. Guarda los volcados en `files/` y borra los de más de 30 días.

## 9. Problemas frecuentes

**La base de datos no arranca («container teampass-db is unhealthy»).**
Mira el registro: Container Manager → Contenedor → teampass-db → Detalles → Registro. Si pone «Permission denied», son los permisos ACL: repite el paso 1. Si no hay error, es lentitud: comprueba que el healthcheck tiene `retries: 30` y `start_period: 180s`.

**«Acceso denegado para el usuario teampass» en el instalador.**
La contraseña lleva caracteres que el instalador altera, o la base de datos se creó con otra contraseña. Pon una contraseña solo de letras y números y vacía la carpeta `db` (ver «Reinstalar desde cero»). Para comprobar la conexión: Contenedor → teampass-db → Terminal → Crear:

```sh
mariadb -u teampass -p"$MARIADB_PASSWORD" -e "SELECT 'CONEXION OK';"
```

**Contenedor con un prefijo raro (por ejemplo `26ee7030df4b_teampass-db`) o «fantasma» que no se puede detener.**
Container Manager se quedó a medias al recrear el proyecto. Ejecuta `scripts/limpiar-contenedores.sh` como root y reinicia Container Manager desde el Centro de paquetes (los demás contenedores se paran uno o dos minutos).

**Sale siempre el instalador.**
El asistente no se completó o no se reinició el contenedor. Si en el registro de `teampass-app` pone «TeamPass is not configured yet», termina el asistente.

**«Las credenciales no coinciden» al entrar.**
El usuario es `admin`, no el nombre ni el correo del asistente.

## Reinstalar desde cero

**Borra la base de datos y la configuración de TeamPass.** Solo si no hay datos que conservar.

Detén el proyecto, ejecuta `scripts/reinstalar-desde-cero.sh` como root y después Proyecto → Acción → Compilar.

## Seguridad

Este repositorio no contiene ninguna contraseña, clave ni certificado real. El `.gitignore` impide subir por error claves (`*.key`, `*.pem`), certificados, `.env` y las carpetas de datos. Si haces un fork para tu instalación, **no subas nunca** tu `docker-compose.yml` con las contraseñas cambiadas.

## Fuentes

- [Repositorio oficial de TeamPass](https://github.com/nilsteampassnet/TeamPass): guía Docker (`docs/DOCKER.md`), `docker-compose.yml` y script de arranque.
- [teampass.net/install](https://teampass.net/install): requisitos e instalación.

## Licencia

[MIT](LICENSE). Úsalo bajo tu responsabilidad.
