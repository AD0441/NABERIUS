# Privacidad

Naberius no crea cuentas ni envía documentos, bibliografía o imágenes a servicios remotos. No incluye analítica, publicidad ni IA. Escribir, guardar, recuperar e importar funciona localmente.

Las únicas salidas de red previstas son el enlace Ko-fi al pulsarlo y, por acción explícita en Configuración → Composición, las descargas de paquetes que realiza Tectonic. Ese motor consulta su repositorio tipográfico, no un servicio de composición al que subir el documento.

Los datos de usuario se almacenan en los .nab elegidos y en `~/Library/Application Support/Naberius/` (recientes, biblioteca, plantillas, recuperación e historial con nombre). Los archivos temporales de exportación se crean en el directorio temporal del sistema. No contienen credenciales. Las recuperaciones se descartan únicamente desde la interfaz o mediante administración local del usuario.

La importación analiza los paquetes LaTeX como datos. La composición utiliza sus clases y macros originales mediante Tectonic `--untrusted`, sin shell-escape, dentro de una frontera del sistema de archivos y procesos; la composición normal deniega la red. La app no usa App Sandbox global: el aislamiento se aplica al proceso compilador. No se ejecutan binarios ni scripts de un ZIP editorial. El bundle tiene firma ad hoc.

Las notas de revisión se guardan dentro del .nab y su recuperación. Solo las notas elegidas se incluyen al exportar una copia PDF anotada. El historial no viaja con el .nab; las versiones se exportan mediante acción explícita. Los temporales del ZIP editorial se eliminan al cerrar su vista; los archivos que el usuario exporta se conservan en su destino.
