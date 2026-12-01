# Escritura, revisión e intercambio — 0.13.0

Esta entrega completa las herramientas locales acotadas del lote 4, Markdown 6A y N6–N9 del estudio de editores. Conserva el lienzo orientativo y el PDF LaTeX como vistas distintas. No introduce IA, cuentas ni servicios. La [evidencia de las vistas y su procedencia](writing-tools/README.md) distingue las capturas sintéticas de las pruebas funcionales; [TESTING](TESTING.md) registra la validación de la entrega.

## Escritura

El contador del pie abre palabras y caracteres del cuerpo, la selección y el resumen por separado. Los caracteres se cuentan como grafemas Unicode; «sin espacios» excluye todos los caracteres de espacio, incluidos los saltos de línea. El cuerpo excluye objetos adjuntos, bibliografía y contenido generado. Se calcula después de una pausa de 300 ms fuera del actor principal, con invalidación al cambiar de documento; la selección se toma del texto nativo.

En Concentración, «Seguir el cursor al escribir» centra la línea al escribir en lienzo continuo. Es opcional y conserva la preferencia local. No actúa al seleccionar, desplazarse manualmente, trabajar con objetos o usar páginas/dos columnas. No sincroniza automáticamente el PDF. Cambiar al modo Páginas conserva el flujo por columnas existente.

## Historial local

Documento → Historial local guarda instantáneas con nombre, imágenes, bibliografía, plantilla, notas y UUID semánticos. Hasta 12 versiones y 128 MB por identificador de documento; los límites consideran el contenedor JSON completo. Una nueva versión elimina las más antiguas si se supera la retención. No hay instantáneas por pulsación ni dependencia de Git.

«Comparar» muestra cantidades de palabras, objetos y referencias; no es un diff textual. «Abrir copia» genera otro identificador de documento, conserva los destinos internos y deja el trabajo anterior en recuperación. No sobrescribe el archivo abierto. El historial sigue al .nab cuando cambia de carpeta en el mismo Mac; no viaja dentro del documento. «Exportar versión .nab» permite transportar una instantánea. Cada versión usa el contenedor con checksum y se verifica al leer. Una versión dañada aparece señalada con opción de eliminar bajo confirmación; las versiones sanas siguen accesibles y se puede seguir guardando mientras haya capacidad. Las dañadas cuentan para el límite de espacio y retención.

## Notas y PDF

Documento → Notas de revisión permite escribir, editar, resolver, reabrir y eliminar notas sobre el párrafo u objeto seleccionado. Las notas usan UUID, se guardan en .nab y en el diario de recuperación, y admiten deshacer. Un destino eliminado queda señalado. Los documentos que contienen notas requieren schema 6 y Naberius 0.13.0 o posterior; documentos que nunca han incorporado notas conservan el esquema mínimo anterior; no se degrada automáticamente un esquema 6 ya guardado.

Las casillas eligen las notas para una copia PDF. Se exige la composición actual, mapa SyncTeX correspondiente y ubicación comprobada para cada nota marcada. Un objeto se localiza en su párrafo contenedor; no se promete precisión dentro de una celda o fórmula. Una nota sin destino o ubicación bloquea el exportado hasta desmarcarla o recomponer. El PDF original no se modifica. La copia contiene anotaciones estándar de texto de PDFKit; las páginas rotadas se rechazan. Si el documento cambia durante la preparación se exige actualizar el PDF.

## Markdown

Documento → Exportar → Markdown con recursos muestra las diferencias antes de guardar una carpeta nueva. Incluye `document.md`, imágenes con rutas relativas y nombres UUID, `references.bib`, `references.json`, `metadata.json` y `EXPORT-REPORT.txt`.

Conserva jerarquía, listas, énfasis, enlaces compatibles, tablas Markdown, notas al pie con extensión y fórmulas TeX. El lector de destino debe admitir tablas y matemáticas; PDF/TIFF requieren soporte propio. Citas, bibliografía y referencias cruzadas quedan estáticas. No conserva la plantilla, columnas, fuentes, paginación ni numeración automática. Las notas de revisión permanecen en el .nab. Conserva el original para seguir editando sin pérdidas.

## ZIP editorial

Documento → Exportar → ZIP editorial prepara un proyecto temporal mediante el exportador LaTeX existente. Muestra entrada, archivos y licencias identificadas antes de guardar. `NABERIUS-EXPORT.json` registra la entrada, rutas relativas, tamaños, SHA-256, licencias identificadas y advertencias. Se vuelven a comprobar los archivos antes de comprimir y se verifica la integridad ZIP. No ejecuta código del paquete. El proyecto original y sus recursos conservan la organización que utiliza el exportador, incluidos los ejemplos/PDF de referencia de los ZIP importados: revisa el inventario antes de compartir.

El ZIP no certifica arXiv ni cumplimiento de las normas editoriales. Una licencia no identificada debe revisarse con el proveedor. Los requisitos de TeX, fuentes y clase siguen siendo los del proyecto; el ZIP no incorpora el motor ni toda la caché TeX.

## Ficha de citas

Selecciona una cita y abre su ficha desde la barra o con ⌥⌘C; también con doble clic sobre la cita. Presenta los registros del documento, autor, título, año, publicación y localizador. Permite editar cada registro o la cita completa. Admite citas múltiples. No identifica citas mediante posiciones adivinadas en el PDF ni consulta servicios externos.

## Decisiones sobre los otros motores y DOCX

La viabilidad de LuaLaTeX/Biber se mantiene descartada para esta entrega: requieren otra distribución, procesos auxiliares y una nueva frontera de aislamiento/verificación. No se relaja la seguridad para ejecutar paquetes editoriales ni se instala una distribución completa automáticamente. La detección y el diagnóstico siguen disponibles. La clase ausente de CJS requiere el archivo real de su proveedor.

DOCX queda fuera de 6A: tablas, bibliografía y fórmulas necesitan decisiones de conversión y validación propias. Añadir Pandoc/TeX Live solo para convertir ampliaría instalación y mantenimiento; Markdown cubre el intercambio sencillo aprobado. Accesibilidad integral, notarización e instalación en otro Mac conservan su estado pendiente.

## Continuidad visual

Las hojas de historial, notas y exportación, los conteos y la ficha de cita amplían los controles SwiftUI/AppKit y las superficies semánticas de Aqua/Dark Aqua. Conservan la tipografía documental Latin Modern, el sello, **Creado por Sebastián Pastén F.** y [Ko-fi de la familia](https://ko-fi.com/C0C51WQ1T0). No introducen tokens globales nuevos. [DESIGN](../DESIGN.md) y [BRAND](BRAND.md) conservan su alcance histórico; la [evidencia de esta ampliación](writing-tools/README.md) registra los estados de 0.13.0.
