# Cambios

## 0.13.1 — 2026-12-23

- Un solo flujo de adopción de documentos y una cola de recuperación con reintentos y errores propagados al cierre, incluso desde Inicio. Apertura de checkpoints sin documentos vacíos adicionales.
- Citas canceladas sin alertas; formato aplicado por UUID semántico, conservando párrafos vacíos, contenido multilínea y anclas de notas.
- Autores formados por delimitadores sin cierre inesperado; numeración de ecuaciones de bloque coherente con LaTeX.
- Índice inmutable por render para objetos, recursos, títulos y números; elimina recorridos repetidos sin modificar el esquema .nab.
- Cancelación comprobada antes de confirmar exportaciones y eliminación de estados/parámetros sin uso. [Informe y medición](docs/quality/README.md).

- Generación de LaTeX medida con 600 objetos sintéticos: 483 → 10 ms, con salida idéntica. Es una medida de esa operación, no de la app completa.
- Publicación del paquete optimizado, página principal y documentación actualizadas; conservación local de la versión anterior 0.13.0.

## 0.13.0 — 2026-12-01

- Historial local con versiones nombradas, comparación de cantidades, retención y apertura como copia.
- Notas sobre UUID de párrafo/objeto, estados y deshacer; schema 6 y recuperación compatibles. Copia PDF con anotaciones estándar solo con SyncTeX vigente.
- Exportación Markdown con imágenes relativas, bibliografía e informe de pérdidas; ZIP editorial con inventario, licencias, hashes y verificación de integridad.
- Conteos de texto/selección/resumen, cálculo diferido y seguimiento opcional de escritura en Concentración continua.
- Ficha de citas múltiples, localizador y edición de registros locales.
- Publicación del motor incluido y mejoras 0.8–0.12 que no tenían paquete público actualizado.

## 0.12.0 local — 2026-11-30

- Tectonic oficial 0.17.0 arm64 incluido, con descarga de desarrollo fijada por SHA-256, firma anidada y comprobación local de arquitectura, versión e integridad. No depende de Codex.
- Primer uso con preparación explícita de paquetes/fuentes y comprobación posterior sin red; caché con rutas físicas y alias de macOS.
- Catálogo con origen de miniatura, referencia del ZIP y prueba local separada. Probar una plantilla conserva el documento activo.
- Caché de pruebas ligada al paquete, motor, recursos y revisión del documento sintético, con PDF íntegro verificado. Estados y registro para recursos/clases ausentes.

## 0.11.0 local — 2026-11-30

- Guía de ancho de columna y aviso de reducción en el editor contextual de ecuaciones. El PDF actualizado aporta medidas reales; la vista rápida se identifica como orientativa.
- Propuestas de dos o tres líneas, continuadas o alineadas, con vista previa, aplicación explícita y un solo deshacer. Se conservan términos, UUID, numeración y referencias.
- Cambio explícito y reversible de una ecuación en línea a bloque. Propuestas anteriores se bloquean al editar o cambiar de documento.
- Sin cambios del esquema de archivo ni nuevas dependencias; pruebas reales en una/dos columnas y plantilla ZIP.

## 0.10.0 local — 2026-11-30

- Vista matemática rápida SwiftMath en el editor contextual, con cálculo fuera del actor principal, caché acotada y acceso a la prueba Tectonic.
- Buscador de 68 símbolos y seis fragmentos, categorías, favoritos y 12 recientes persistentes. Inserción en parte activa con UUID, cursor y deshacer conservados.
- Símbolos nuevos con representación matemática explícita en LaTeX. No se añade un esquema de archivo.
- Recursos y licencias de SwiftMath incluidos en el paquete; ensayo de carga de fuentes desde bundle sin red.

## 0.9.1 local — 2026-11-29

- Diagnósticos LaTeX con contexto multilínea, avisos de paquetes/fuentes/espaciado y prioridad correcta de errores fatales.
- Deduplicación por mensaje y ubicación, incluidas rutas entre comillas y archivos editoriales distintos. La navegación conserva su mapa explícito de bloques.
- Tiempo de composición agotado diferenciado de cancelación, con registro parcial conservado; un fallo siempre aparece como error aunque su registro solo contenga avisos.
- Estudio de Overleaf documentado con commit y fuentes; implementación nativa sin nuevas dependencias ni servicios.

## 0.9.0 — 2026-11-23

- Panel «Revisar documento» junto al editor, con referencias cruzadas/citas rotas, imágenes ausentes y comprobaciones bibliográficas locales.
- Posibles duplicados por DOI o título/autores/año; edición de la referencia señalada conservando su identidad y sin fusión automática.
- Avisos de LaTeX con origen y versión, ubicación solo mediante el mapa de bloques y registro conservado en fallos. Los resultados anteriores se invalidan tras editar y se conserva el último PDF válido.
- Verificación funcional y renders nativos documentados en TESTING.md. El recorrido físico de la interfaz sigue pendiente. Las revisiones locales 0.7.1–0.8.2 anteriores se describen en ese mismo registro.

## 0.8.2 — 2026-11-23

- Ajuste de páginas al borrar, selección y deshacer entre columnas; reordenación nativa de tablas conservando celdas e identificadores.
- Preparación explícita de recursos de LaTeX desde los errores y Configuración, con verificación posterior sin conexión.
- Detección del motor actual del sistema, ruta seleccionada y runtime local disponible.

## 0.8.1 — 2026-11-05

- La página editable sigue las dos columnas de la plantilla en Escritura y Editor + PDF. Las fórmulas del PDF respetan el ancho de su columna.

## 0.8.0 — 2026-11-05

- Ecuaciones estructuradas con fracciones, raíces, potencias y operadores anidados, matrices y líneas alineadas; edición en contexto y prueba con LaTeX.
- Acciones de insertar, eliminar y reordenar filas/columnas desde la celda activa, conservando selección e identidad.
- Schema 5 para matemática estructurada, con lectura de documentos anteriores.

## 0.7.1 — 2026-11-04

- Acceso directo a Resumen / Abstract desde Documento y la barra del editor, con edición amplia y campos editoriales independientes por idioma.

## 0.7.0 — 2026-11-02

- Navegación SyncTeX entre el editor y el PDF real: ⌥⌘J o botón para localizar el párrafo; ⌘-clic en el PDF para volver al editor, también desde el modo PDF.
- Mapa por composición ligado a UUID, revisión y PDF; se bloquean saltos con una prueba desactualizada y se descartan consultas atrasadas.
- Resaltado del destino y conservación de la página/posición del visor al recomponer el mismo documento.
- Lector oficial SyncTeX 1.31 integrado con licencia MIT, sin ejecutable externo ni cambios del locale global. Consultas fuera del actor principal.
- El formato .nab conserva sus esquemas existentes; la información de sincronización es temporal.

## 0.6.0 — 2026-11-01

- Citas narrativas calculadas por CSL: autores múltiples, instituciones, títulos sin autor y desambiguación que actualiza citas anteriores. APA distingue conjunción narrativa y ampersand parentético; los grupos narrativos conservan cada fuente.
- Pegado de rangos TSV dentro de las tablas mediante ⌘V, con comillas, tabulaciones y saltos internos; expansión hasta 200 × 30, validación completa y un solo deshacer/rehacer.
- Listas automáticas de figuras y tablas desde Insertar, con vista del editor, formato de clase y páginas definitivas en LaTeX. Las tablas continuadas no duplican entradas.
- Schema 4 para los nodos nuevos, fragmentos portables y recuperación de diarios anteriores; lectura de documentos existentes conservada.
- Revisión de los 175 requisitos y evaluación de soluciones de GitHub, con evidencia y límites documentados.

## 0.5.0 — 2026-10-31

- Vistas configurables Escritura, Editor + PDF y PDF. Actualización automática tras una pausa, cancelable, sin red implícita y con errores en línea.
- Tipografía orientativa inferida de la clase; controles del editor separados del formato editorial y opción de ancho de columna.
- Artículo libre de dos columnas, separación y márgenes por lado, conservados en schema 3.
- Compatibilidad T1 para clases clásicas que seleccionan Times: evita sustitución tipográfica bajo Tectonic conservando los recursos originales.
- Importación de IEEEkeywords, resúmenes bilingües, financiación y metadatos de publicación. El estilo bibliográfico declarado después del cuerpo tiene prioridad sobre el BST incluido.
- Completar recursos de paquetes y crear diseños libres sin sustituir los originales. IEEE, JIMIS e IJISA/MECS compuestos con los ZIP aportados; CJS identificado como incompleto por falta de clase.

## 0.3.0 — 2026-10-30

- Sello minimalista: un asta, dos barras y una curva abierta; recursos con ajuste óptico por tamaño.
- Tablas editables en el documento, Tab/⇧Tab/Intro/Esc, desplazamiento y deshacer por celda. Vista abreviada sin pérdida de filas; longtable con encabezados repetidos en PDF.
- Importación bibliográfica revisable: @string, concatenación, herencia, nombres y acentos; preservación de originales y campos adicionales, con advertencias explícitas.
- Catálogo español externo compartido por interfaz y núcleo; licencias incluidas en la app.
- Preparación de publicación AGPL-3.0-or-later siguiendo las convenciones de main de la familia.


## 0.2.0 — 30 de octubre de 2026

Revisión de la conexión entre escritura visual y composición LaTeX a partir de los requisitos originales.

- Latin Modern Roman incluida y compartida por TextKit y fontspec; títulos documentales en la misma familia.
- Logotipos LaTeX/TeX tipográficos sin alterar texto, selección ni portapapeles.
- PDF del motor dentro del espacio de trabajo, revisión explícita, estado desactualizado, navegación, zoom y registro.
- Fórmulas visuales compuestas con Tectonic para inspector y lienzo.
- Clases reales de artículo, informe, tesis, libro y carta; cabeceras, pies, sangría, anexos y separadores.
- Tres estilos distintos de tabla en LaTeX, copiado portable con dependencias y controles de plantilla protegidos.
- Mapeo seguro de clases, márgenes, fuentes y dependencias de plantillas externas; activación predeterminada.
- Ediciones simples proyectadas solo al párrafo afectado; regresiones de listas, párrafos y protección de la prueba PDF.

## 0.1.0 — 30 de octubre de 2026

Primera implementación local de Naberius para macOS y Apple Silicon. Editor semántico nativo, inicio y recientes, plantillas, biblioteca local y del documento, citas CSL, objetos académicos con inspector, búsqueda/reemplazo, guardado .nab comprimido y atómico, diario de recuperación, exportación LaTeX y PDF con Tectonic. Identidad geométrica original dentro de la familia METATRON, firma del autor y Ko-fi bajo interacción explícita.

Versión de desarrollo sin publicación en GitHub. Ver docs/LIMITATIONS.md y docs/STATUS.md para las capacidades todavía parciales.

- Apertura de documentos mediante panel nativo no bloqueante y filtro por extensión resistente a cambios de ubicación.
- Instalación local en `~/Applications`, acceso desde la raíz del proyecto y ZIP firmado verificado, evitando metadatos de sincronización del Escritorio.
