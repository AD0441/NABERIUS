# Conservación del proyecto

La entrega actual es 0.13.1, build 19. `dist/` mantiene un único paquete `Naberius.zip` y su `Naberius.zip.sha256`.

`Version-anterior/` conserva solo 0.13.0, build 18: el ZIP de la app publicada, su código fuente del tag `v0.13.0` y sus checksums. Esta copia local está excluida de Git. La copia anterior 0.9.0 se retiró a la Papelera al preparar 0.13.1; el historial de Git conserva todas las revisiones. La aplicación anterior que reemplaza el instalador también queda en la Papelera.

En la limpieza del 5 de diciembre de 2026 se retiraron 199 archivos: proyectos de prueba locales, capturas duplicadas de `.impeccable/review`, logs anteriores a 0.12, exports tipográficos reproducibles, fuentes duplicadas, metadatos de Finder y un checksum redundante. Se trasladaron a una carpeta propia de limpieza en la Papelera, con inventario, para permitir recuperar cualquier elemento.

Se conservan los registros actuales 0.13.0/0.13.1, las capturas y ejemplos enlazados en la documentación, la portada y recursos de marca, los requisitos, fuentes y licencias activas, el motor fijado en `.vendor`, los scripts, las pruebas y la configuración del proyecto. La limpieza verificó sus hashes y no cambió archivos Swift ni documentos de ejemplo.
