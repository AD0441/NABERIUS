# Conservación del proyecto — 5 de diciembre de 2026

La raíz conserva el código actual 0.13.0, build 18. `dist/` mantiene un único paquete `Naberius.zip` y su `Naberius.zip.sha256`. La app instalada en Aplicaciones no se modificó.

`Version-anterior/` contiene una sola copia comprimida del proyecto anterior disponible en Git: 0.9.0, build 13, commit `7af22d0`. Incluye sus archivos versionados y un LEEME con SHA-256; está excluida de nuevas publicaciones por ser una copia local generada. Los temporales de versiones intermedias 0.10–0.12 ya no estaban disponibles como proyectos separados. El historial de Git no se reescribió.

Se retiraron 199 archivos: proyectos de prueba locales, capturas duplicadas de `.impeccable/review`, logs anteriores a 0.12, exports tipográficos reproducibles, fuentes duplicadas, metadatos de Finder y un checksum redundante. Se trasladaron a una carpeta propia de limpieza en la Papelera, con inventario, para permitir recuperar cualquier elemento.

Se conservan los registros 0.12/0.13, las capturas y ejemplos enlazados en la documentación, la portada y recursos de marca, los requisitos, fuentes y licencias activas, el motor fijado en `.vendor`, los scripts, las pruebas y la configuración del proyecto. La limpieza verificó sus hashes y no cambió archivos Swift ni documentos de ejemplo.
