# Kinton

Selector de fondos para Wayland basado en [omak4rd standalone](https://github.com/ikk1g/omak4rd/tree/standalone-app). Muestra una baraja de imágenes, vídeos y favoritos con paletas de Matugen. Incluye búsqueda en Wallhaven.

## Idioma del instalador · Installer language

El menú ASCII y los mensajes propios de la instalación y del diagnóstico usan el primer valor no vacío de `KINTON_LANG`, `LC_ALL`, `LC_MESSAGES` y `LANG`. Las variantes de español, como `es_ES` y `es_MX`, activan el español. El resto usa inglés. Puedes forzar el idioma para una ejecución con `KINTON_LANG=es ./setup` o `KINTON_LANG=en ./setup`.

Run `./setup` to detect the system language, or use `KINTON_LANG=en ./setup` for English and `KINTON_LANG=es ./setup` for Spanish. External tools use their own translations.

## Instalar

Para instalar la versión 1.0 desde GitHub, ejecuta en una terminal de Wayland

```bash
git clone --branch v1.0 --depth 1 https://github.com/ikk1g/kinton.git && cd kinton && ./setup
```

Desde el directorio del proyecto, en una terminal de tu sesión gráfica y como usuario normal, ejecuta `./setup`. El menú muestra la distribución, el compositor y quién gestiona el fondo. Elige **1** para instalar o actualizar. Para instalar directamente usa `./setup --yes`. Con `./setup --yes --no-bind` se omite la edición del compositor.

Se necesita Bash, una sesión Wayland con layer-shell y acceso a Internet si faltan componentes. En Arch y Void el gestor de paquetes puede pedir sudo. Kinton no instala ni reemplaza el compositor ni el shell de escritorio.

| Sistema | Instalación |
| --- | --- |
| Arch y derivados | Pacman, con Quickshell existente si ya está instalado |
| Void y d77void | XBPS. Si falta WebP, se extrae solo el complemento de la versión correspondiente de Qt, verificando SHA-256 con el índice de XBPS |
| NixOS | Nix con flakes habilitados para el comando. El entorno queda enlazado en `~/.config/kinton/runtime` y no cambia el perfil ni requiere rebuild |

El instalador añade Material Symbols Rounded si falta, un lanzador en el menú, el comando `~/.local/bin/kinton` y una copia de la aplicación en `~/.config/kinton`. Respeta XDG_CONFIG_HOME y XDG_DATA_HOME. Los ajustes y favoritos sobreviven a la actualización. Si tu terminal no encuentra el comando usa la ruta completa o añade `~/.local/bin` a PATH.

## Usar

Abre **Kinton** desde el menú o pulsa **Super+Alt+W**. Pon los fondos directamente en `~/Pictures/Wallpapers` o cambia la carpeta en el engranaje. Si ya existe solo `~/Pictures/wallpapers`, se utiliza esa carpeta.

| Comando | Función |
| --- | --- |
| `kinton toggle` | Arrancar si hace falta y abrir o cerrar |
| `kinton wallhaven` | Abrir la búsqueda en línea |
| `kinton set "foto.jpg"` | Aplicar por nombre o ruta |
| `kinton current` | Consultar el fondo |
| `kinton daemon` | Iniciar en segundo plano |
| `kinton log` y `kinton stop` | Ver registro o detener |
| `./setup status` y `./setup doctor` | Detectar la sesión o revisar dependencias e IPC |
| `./setup update` | Volver a instalar desde esta copia local |

## Integración

Kinton consulta los servicios cuando arranca. Tienen prioridad DMS, Noctalia 5, Noctalia 4 e iNiR, en ese orden. DMS recibe `dms ipc call wallpaper set`. Noctalia usa [wallpaper-set](https://docs.noctalia.dev/noctalia/v5.2.0/ipc/media-and-ui/) o el IPC de Quickshell en v4. Para iNiR se busca una instancia activa y se llama a [switchwall.sh](https://github.com/snowarch/iNiR/blob/6f808a11527c33e36fbb324b1f52c584bd21c99a/scripts/colors/switchwall.sh) con `--image`. Se mantiene el soporte heredado de Omarchy. Cada gestor determina los formatos admitidos y la aplicación del tema. Una selección global puede cambiar el fondo de todos los monitores.

Sin gestor reconocido, Quickshell dibuja el fondo y Matugen ejecuta las plantillas que tengas configuradas. Evita otros procesos de fondo simultáneos. Puedes personalizar la orden en el engranaje. Usa `auto` para recuperar la detección, o deja la orden vacía para el modo autónomo. Si cambias de shell en la misma sesión, ejecuta `kinton stop` y después `kinton toggle`.

El instalador intenta añadir el atajo en Mango, Niri, Hyprland (Lua o hyprlang) o Umbriel. En modo autónomo también añade el arranque. Guarda una copia previa en `~/.config/kinton/backups`. Comprueba conflictos habituales, aunque configuraciones generadas, variables e inclusiones externas pueden requerir revisión. No sustituye enlaces de Home Manager ni crea una tabla de atajos de Umbriel que eliminaría sus valores predeterminados. En estos casos usa el lanzador y registra en tu configuración declarativa `~/.local/bin/kinton toggle` y, para el inicio autónomo, `~/.local/bin/kinton daemon`. El arranque XDG de respaldo depende del gestor de sesión.

## Verificación y alcance

Ejecuta `tests/check.sh` para comprobar detección, adaptadores simulados, generación de configuraciones, conflictos y reinstalación. Si hay Niri o luac en PATH, también se valida KDL o Lua. Se ha probado la sesión real en d77void con Mango y DMS. Los demás escritorios requieren pruebas en sesión antes de dar por verificada cada combinación. El menú indica compatibilidad por plataforma y el instalador comprueba el IPC tras arrancar.

El menú y la separación de detección, dependencias y diagnóstico se inspiran en [iNiR](https://github.com/snowarch/iNiR/tree/6f808a11527c33e36fbb324b1f52c584bd21c99a/sdata/lib). Licencia GPL-3.0. Véanse LICENSE y NOTICE.
