# Verificación — 30 de octubre de 2026

Conservación actual — 23 de diciembre de 2026: los registros completos de la raíz se limitan a 0.13.0 y 0.13.1. Los anteriores se recuperan desde Git o la copia fuente de la versión anterior. Se retiraron logs antiguos, exports reproducibles y copias de revisión duplicadas. Sus menciones siguientes describen ejecuciones históricas; los archivos versionados anteriores se recuperan desde Git. La evidencia actual de uso, diseño y licencias permanece. Ver [limpieza del proyecto](PROJECT_CLEANUP.md).

**Estado histórico 0.2.0: 40 pruebas correctas.** La sección inicial conserva las mediciones y ensayos de 0.1.0; la revisión 0.2.0 al final detalla la nueva composición y sus evidencias.

## Entorno

MacBook Pro Apple M1, 8 GB, arm64. Swift 6.4 de Xcode instalado; proyecto en modo Swift 6 con mínimo de herramientas 6.2. App nativa para macOS 14+. Compilación de desarrollo: los números no son garantías de rendimiento de una versión optimizada.

## Pruebas ejecutadas

Comando final: `NABERIUS_COMPOSE=1 NABERIUS_BUILD_DIR=/tmp/naberius-build ./script/test.sh`.

**22 pruebas Swift Testing pasaron**, incluidas variantes parametrizadas, en los targets NaberiusCoreTests y NaberiusAppTests. Resultado íntegro: `test-results.txt`. Se probaron:

- Round-trip de bloques, marcas, imágenes, bibliografía, plantilla, UUID y cursor.
- Rechazo de truncamiento, corrupción e información de tamaño insegura.
- Renumeración de figuras y detección de referencias cruzadas con destino ausente.
- Cambio de plantilla sin alterar semántica ni plantilla original.
- Guardado atómico, modificación externa, conflicto y recuperación íntegra.
- Diario: edición posterior al snapshot y transacción final interrumpida.
- Búsqueda Unicode, mayúsculas, palabra completa y reemplazo literal.
- Importación de campos representados de BibTeX, RIS y CSL-JSON.
- Citas y bibliografía reales con APA 7, IEEE, Vancouver/NLM y Chicago; narrativa, múltiples referencias y localizador.
- Análisis de plantillas seguras e incompatibles sin ejecutar código externo.
- Edición nativa: marcas, enlaces, estilos, nodos, UUID estables y Enter después de título.
- Destino exacto del esquema por UUID después de marcadores de listas.
- Proporción de figuras verticales al limitar su altura.
- Listas nativas: aplicación inmediata y salida de lista vacía, tanto viñetas como numeración.
- Composición real con Tectonic: texto, cita CSL, tabla, figura, ecuación, referencia cruzada, nota e índice. PDF producido y documento fuente intacto.

El capturador de evidencia de ventanas solo se incluye en compilaciones DEBUG. La batería final se ejecutó después de los cambios de apertura nativa y del capturador.

## PDF real

`ejemplo-composicion.pdf` tiene 3 páginas. La primera se renderizó con PDFKit sobre blanco y se inspeccionó visualmente (`ejemplo-pdf-pagina-1.png`). El texto extraído conserva títulos, tabla, fórmula, referencia, nota, índice y bibliografía (`pdf-content-verification.txt`). La figura puede flotar a otra página: es comportamiento de composición LaTeX, no pérdida del recurso.

La preparación inicial descargó paquetes del repositorio de Tectonic por acción de prueba. Una ejecución restringida sin red detectó métricas aún ausentes; se repitió la preparación con red habilitada y terminó correctamente. La última composición con caché preparada tomó aproximadamente 4,0 s en esta prueba.

## Verificación interactiva

Se abrió la app empaquetada y se inspeccionó su árbol AX y la ventana real. Se comprobó el esquema de títulos, la firma del autor, el enlace Ko-fi, el editor, los modos páginas/continuo y la configuración de apariencia.

Se alternaron 20 veces los dos modos: contenido de 129 palabras conservado. Una sustitución posterior afectó al título que estaba seleccionado antes de alternar, verificando conservación de selección. Deshacer restauró el original. El guardado nativo creó `docs/examples/El oficio de escribir.nab` y la barra indicó «Guardado».

Las capturas claro/oscuro están en `.impeccable/review/` y se copian a `editor-claro.png` y `editor-oscuro.png`. Son capturas de la app, no maquetas. El capturador nativo puede representar SF Symbols de sidebar de forma diferente al compositor en pantalla; ese alcance se entrega al revisor independiente.

Hubo fallos de la conexión de automatización después de cerrar diálogos; una muestra del proceso mostró el hilo principal esperando eventos y no un bloqueo de la app. El proceso se reabrió con el script de desarrollo para continuar la inspección. No se presenta esa herramienta como auditoría completa con VoiceOver.

## Medidas

Documento sintético de 3.000 párrafos / 150.000 palabras: compresión y reapertura verificadas en ~0,067 s en la última ejecución del test; archivo de 87.296 bytes. El tiempo excluye construcción previa del modelo y no mide latencia de tecleo. La prueba completa, con conteo y comparación, tomó ~0,23 s.

Una muestra de proceso después de guardar mostró huella física de 60,8 MB y pico de 112 MB durante esa sesión. El hilo principal estaba inactivo esperando eventos. Es un escenario corto de desarrollo, no una medición completa de batería, memoria con imágenes grandes o escritura extensa. Evidencia: `performance-sample.txt`.

## Pendiente

La cobertura crítica no certifica todos los requisitos P0. Faltan auditoría completa con VoiceOver, navegación y desbordes con todas las variantes de objetos, estrés sostenido de tecleo, revisión óptica completa de Finder/Dock y compatibilidad avanzada de plantillas. Ver STATUS.md y LIMITATIONS.md.

## Comprobación posterior a la revisión visual

El revisor independiente pidió dos correcciones: hit areas de navegación de ancho completo y selector de zoom compacto. Ambas se aplicaron en un lote y se recompiló la app. El clic de la fila Inicio pasó a abrir Inicio; desde allí «Abrir» releyó el .nab guardado y mostró sus títulos, viñeta y 129 palabras con estado Guardado. Se recapturaron las dos apariencias. Esta verificación de correcciones no sustituye la auditoría completa de accesibilidad ni implica cierre del P0.

El pase de veredicto independiente marcó ambas correcciones como resueltas (`ship` limitado a esos dos hallazgos). Informe completo: `.impeccable/review/finish-review.md`. No se interpreta como certificación de toda la superficie o del P0.

Tras añadir esas dos regresiones funcionales se ejecutó de nuevo la batería completa: 17 pruebas de core y 5 de app, todas correctas. La batería final volvió a pasar después del ajuste del selector de apertura descrito a continuación.

## Apertura y empaquetado final

Se presentó el selector de documentos con `beginSheetModal`/`begin`, sin un bucle modal anidado, manteniendo una única instancia activa. El filtro habilita directorios y archivos `.nab` aunque Launch Services esté actualizando la ubicación del bundle. Desde la instalación en `~/Applications/Naberius.app`, la selección y apertura nativas de `docs/examples/El oficio de escribir.nab` mostraron el editor con sus tres títulos de sección, viñeta, 129 palabras y estado Guardado. Esta vez la inspección AX continuó correctamente después de cerrar el selector. Se reabrió con ⌘O y se canceló: el documento conservó sus 129 palabras y el estado Guardado.

La carpeta Escritorio recibe metadatos del proveedor de archivos que invalidan la verificación estricta de un bundle suelto. El empaquetador firma en una carpeta temporal, crea `dist/Naberius.zip` y coloca la copia ejecutable en `~/Applications`; el acceso de la raíz apunta a ella. Se verificaron la firma ad-hoc de esa copia y la de una extracción nueva del ZIP con `codesign --verify --deep --strict`. No se entrega un bundle suelto en `dist`. Resultado de compilación: `build-results.txt`. No hay remotos Git configurados ni se publicó contenido.

## Revisión 0.2.0 — 30 de octubre de 2026

Se releyó la especificación completa y se corrigió la desconexión entre el editor y el motor. La batería final (`test-results-0.2.0.txt`) pasó: 29 pruebas de core y 11 de app, **40 en total**, además de variantes parametrizadas. Incluye:

- Las seis plantillas compuestas realmente por Tectonic, con sus clases article/report/book/letter, cabeceras, pies, anexos, tabla y ecuación.
- Los mismos cuatro OTF Latin Modern en el editor y en el proyecto exportado, con licencia.
- Conservación del texto original y del glifo A del logotipo; guardado de documentos antiguos sin layout.
- Fórmula recortada desde PDF real, sin modificar el documento fuente.
- Copiado de objetos, assets y citas a otro documento, reconexión de destinos y rechazo de UUID ambiguos.
- Bloqueo por propiedades y estado intacto después de un proceso de composición fallido.
- Protección de formato e inserción sobre el editor oculto durante la prueba PDF.
- Ediciones de párrafo central, inserción multilínea, final vacío, listas y UUID estables.

Evidencia tipográfica exportada en `typesetting/`: seis PDF, sus .tex, fuentes/licencias y registros. Se inspeccionaron las renderizaciones del artículo y la fracción; se extrajeron de los diccionarios internos del PDF LMRoman10-Regular/Bold y las familias matemáticas Computer Modern. Los atributos que PDFKit reconstruye para selección textual no se usaron como prueba de la fuente incrustada.

### Escritura extensa

En este M1/8GB y compilación Debug, 40 inserciones nativas sobre 1.000 párrafos / 51.000 palabras tardaron inicialmente 4,3655 s. La proyección se cambió al párrafo afectado en ediciones simples, conservando el recorrido completo para cambios estructurales. Tras corregir el caso de lista/final vacío, la medición de regresión fue 0,0522 s; en la batería final concurrente fue 0,0798 s. El contenido y los 1.000 UUID permanecieron iguales fuera del párrafo editado. Son mediciones de proyección nativa/modelo con NSTextView sin una ventana de escritura sostenida; excluyen duración del diario asíncrono, latencia de pantalla y energía. No se presentan como una garantía general.

### Ventana real

Se abrió el .nab nuevo con Latin Modern, portada de texto, tres títulos y anexo. Se compuso desde la app en ~1,7 s; el árbol AX expuso texto, tabla, raíz y número de página del PDF real. Una tecla ordinaria en la prueba no editó el documento. Al cambiar «conservan» por «mantienen» y volver a prueba se mostró que el PDF estaba desactualizado. Deshacer devolvió el original y las 138 palabras.

La selección de ecuación por teclado abrió sus propiedades; «Componer con LaTeX» mostró la raíz con griegas y trazo TeX tanto en el lienzo como en el inspector. Se inspeccionó la apariencia oscura. El revisor detectó una captura clara con el inspector sin trazo; se añadió representación de plantilla SwiftUI para teñir desde el entorno. También se separó el zoom PDF y se protegieron controles/comandos de edición durante la prueba. Confirmación visual final realizada en el binario instalado: raíz visible también en claro, zoom PDF al 125 %, toolbar de formato ausente y ⌘B/⌘I/x sin cambios de contenido ni guardado. El esquema sale de prueba antes de enfocar un título; una regresión adicional verifica esa guarda. La inspección AX y las capturas no certifican la auditoría completa con VoiceOver.

El revisor independiente cerró los tres hallazgos: contraste del inspector, protección de la selección oculta y zoom independiente. Su `ship` está limitado a ese lote. Las capturas de chrome PDF omiten sus mosaicos internos por una limitación de NSView.cacheDisplay; el contenido sí se vio mediante la captura nativa de CUA. No se interpreta una captura blanca de ese helper como fallo del PDF ni como evidencia de su contenido. Ver `typesetting/finish-review-0.2.0.md`.

## Validación 0.3.0 — 30 de octubre de 2026

La batería con `NABERIUS_COMPOSE=1` pasó 37 pruebas del núcleo y 13 de la app. Se verificaron las seis plantillas, fórmulas reales y tablas de 90 filas en artículo, informe, libro y carta, con encabezado repetido, última fila presente y sin avisos Overfull hbox en esos casos. Las cuatro salidas están en `tables/`; la primera página de article se inspeccionó renderizada.

Después de las correcciones de ventana/hojas se pasó la suite ordinaria completa: 37 pruebas del núcleo y 14 de la app, incluida la nueva selección de registros. Esa ejecución omite integraciones externas cuando no se activa NABERIUS_COMPOSE; la integración LaTeX anterior corresponde al mismo código de composición. Una ejecución adicional dirigida verificó tabla y tipografía tras el ajuste de encuadre. No hubo errores ni avisos del compilador en las ejecuciones finales.

Prueba manual sobre una copia sintética: doble clic abre la cuadrícula en el documento; Tab permite cambiar de celda, escribir y añadir una fila al final; Esc termina y guardar conserva las tres filas. Se confirmó el fondo adaptativo y el encuadre completo, incluida la ayuda inferior, en ambas apariencias. `screenshots/table-{light,dark}.png` son capturas del binario instalado. El árbol AX no expone todos los campos de la cuadrícula interna de NSTextView; la accesibilidad integral sigue pendiente por alcance.

La importación de BibLaTeX mostró dos registros, cuatro advertencias, preámbulo omitido, campos usera/howpublished y comando no interpretado; la selección de un registro importó solo ese registro. En la confirmación final el selector quedó asociado a la hoja de biblioteca, el informe permaneció abierto sin importar automáticamente y «Cancelar» volvió a biblioteca sin añadir entradas. Se confirmó «Importar 1 registro». Las capturas de biblioteca son del informe final, sin datos privados.

La apertura externa de .nab conserva la ventana `main` única. Se verificaron 534 claves de catálogo español incluidas en el recurso empaquetado y los formatos dinámicos. El catálogo antiguo se retiró. El icono exportado se inspeccionó a 256 y 1024; `screenshots/system-app-icon.png` procede de NSWorkspace.icon(forFile:) sobre el bundle instalado, que comprueba el recurso que resuelve macOS. El intento de captura directa del Dock agotó el tiempo de la herramienta; no se presenta como una captura visual del Dock.

El ZIP y la app llevan licencia, copyright, avisos y ruta al código fuente. Firma ad hoc y verificación estricta del bundle, incluida extracción del ZIP; sin notarización. Esta validación no certifica todo P0 ni accesibilidad completa.

## Validación 0.4.0 — 31 de octubre de 2026

La batería completa con SwiftPM clásico y `NABERIUS_COMPOSE=1` pasó 65 pruebas en 26 suites, incluyendo el ZIP Springer recibido mediante `NABERIUS_TEMPLATE_FIXTURE`. Se comprobaron clases de nombres arbitrarios, ZIP con recursos binarios, selección de otra entrada, conservación en `.nab`, copia original en la exportación, edición escapada de metadatos estructurados, título/propiedades/deshacer y tablas de 90 filas en una clase de dos columnas. Se rechazaron rutas ascendentes, absolutas, ambiguas, symlinks, expansión excesiva e índice truncado; el perfil permitió leer un archivo propio del área de trabajo y bloqueó un archivo de prueba situado fuera de ella.

El PDF real de `sn-jnl` incluyó título nuevo, autores/afiliaciones de muestra del paquete, cita numérica resuelta, referencia sintética, fracción y tabla. Su primera página se inspeccionó renderizada. Esta evidencia acredita ese paquete y las clases sintéticas probadas, no compatibilidad con todos los paquetes TeX. Los archivos originales del editor científico permanecen locales y no se redistribuyen en el repositorio.

La revisión de interfaz de 0.4.0 queda diferida por el usuario hasta disponer de la pantalla. Se instalaron y verificaron los bundles locales y el paquete adjunto; el ejemplo español guardado/reabierto y su PDF también se compusieron sin conexión tras preparar la caché de fuentes. No se presenta como verificación del flujo gráfico.

## Revisión de interfaz 0.4.1 — 31 de octubre de 2026

Se importó el ZIP desde el panel de archivos de la app. El catálogo confirmó `sn-jnl`, sus opciones, 16 archivos y nueve BST, sin duplicar la plantilla existente. Se creó un documento y se editaron título, autor y resumen; el documento y las propiedades conservaron los valores Unicode. La primera copia se guardó mediante el panel nativo.

La prueba encontró tres ajustes de uso: llevar al frente el documento creado desde Configuración, mantener visibles las etiquetas de los campos editoriales y conservar Párrafo en la línea vacía posterior a un título. Las correcciones se comprobaron en la app instalada: el documento aparece directamente, las etiquetas se ven junto a sus valores y el texto nuevo no se incorpora al esquema como título.

Una composición sin red informó una métrica de fuente todavía no almacenada (`cmbx9`). Se corrigió el diagnóstico para indicar la preparación desde Configuración → Composición. Al activar allí la descarga explícita, el motor generó el PDF. La inspección final del PDF en la ventana y el guardado de la segunda copia quedaron interrumpidos al bloquearse otra vez el Mac; no se declaran completados. La evidencia con recursos editoriales se conserva localmente y no se redistribuye.

La batería completa pasó 67 pruebas con LaTeX real. Incluye regresiones de identidad/estilo del párrafo final y distinción entre una fuente ausente en caché y un error de sintaxis. La muestra del proceso durante los timeouts de control mostró el hilo principal en su bucle de eventos normal; no se atribuyeron esos timeouts a un bloqueo de Naberius.

### Cierre de la prueba visual

Con la pantalla disponible se completó la revisión del visor en 0.4.1. Un documento nuevo con título, resumen, autor acentuado y texto de cuerpo produjo un PDF de una página con la clase editorial, en 0,8 segundos. Se guardó el `.nab` por el panel nativo, se reabrió desde Finder y se confirmaron los mismos datos, plantilla y estado Guardado. La recomposición tras reabrir tardó 0,9 segundos; el registro confirmó uso exclusivo de caché local. El cuerpo permaneció en Párrafo y el esquema solo conservó Introduction. Se comprobaron zoom 125 % y ajuste a ventana. Los documentos y PDF de evidencia siguen siendo locales. Las cifras describen esas dos composiciones Debug y no se presentan como garantía de rendimiento general.

Esto cierra el visor y la reapertura que se habían documentado como interrumpidos. No certifica todas las combinaciones de paquetes editoriales ni la auditoría de accesibilidad aplazada por el usuario.


## Validación 0.5.0

86 pruebas pasan con integración real de Tectonic; 86 pasan también con el backend SwiftPM nativo. Se verifican pausa y coalescencia de ediciones, cancelación, modo manual, actividad de ventana, error automático sin alerta, aislamiento entre documentos y PDF desactualizado. Los nuevos datos de columnas y márgenes sobreviven a `.nab` schema 3. Un documento de dos columnas con márgenes asimétricos y tabla de 90 filas compone todas las filas. Se acota la retención a dos pruebas PDF por sesión y se eliminan trabajos temporales fallidos. El test de limpieza comprueba que no se borran temporales ajenos.

Los cuatro ZIP aportados se analizaron y tres produjeron PDF real con contenido nativo, cita, referencia, ecuación y tabla. IEEE se recompuso después de corregir la codificación de fuentes; la inspección del PDF confirma Nimbus Roman en lugar del reemplazo Latin Modern. CJS falla por ausencia de su clase; su diagnóstico no se presenta como compatibilidad completa. Los paquetes y resultados locales permanecen fuera de Git.

Se comprobaron las tres vistas en claro y oscuro en la ventana del usuario (1800 × 1159), importación de los cuatro ZIP, variante libre CJS, guardado/reapertura, actualización tras una pausa conservando foco y cursor, interruptor automático y atajo manual ⇧⌘R. Se corrigieron el filtro nativo de archivos, el ancho del menú de apariencia y el ajuste del PDF a la página completa. El test de PDFKit cubre ajuste completo y zoom manual.

La revisión independiente pidió equilibrar el reparto al entrar a Editor + PDF. Se resolvió con un NSSplitView nativo que conserva las vistas hospedadas y la proporción elegida. Se recapturó la entrada desde Escritura en claro/oscuro: 786,5 pt de área de edición sobre 1574 pt útiles; un ajuste manual a 680 pt se conserva al alternar, al igual que la selección de texto. El veredicto de la corrección fue ship, al alcance de ese único hallazgo. Una prueba AppKit verifica reparto, conservación, redimensionado y mínimos. Otra regresión asegura que reabrir sin PDF temporal vuelve a programar la composición aunque la revisión de edición no cambie.

El mínimo de 940 pt y la accesibilidad integral no están certificados visualmente. Las capturas de la plantilla del usuario y los informes detallados permanecen locales.

## Validación 0.6.0 — 1 de noviembre de 2026

`NABERIUS_COMPOSE=1 NABERIUS_BUILD_DIR=/tmp/naberius-native ./script/test.sh`: **101 pruebas** pasan (74 de núcleo, 27 de aplicación), con Tectonic real. Se verificaron CSL APA/Chicago/IEEE/Vancouver, autores múltiples e institucionales, falta de autor, conjunción narrativa APA, afijos/localizadores, numeración y actualización de sufijos de año en citas previas. Los grupos narrativos conservan todos sus autores y años.

Las pruebas TSV cubren comillas escapadas, separadores y saltos internos, CRLF, Unicode, celdas vacías, filas irregulares, límites y rechazo sin truncamiento. AppKit verifica una transacción de deshacer/rehacer que conserva contenido, dimensiones y UUID; el texto de una sola celda mantiene el pegado normal. Las listas sobreviven a guardado, fragmentos y recuperación interrumpida iniciada con schema 1; la recuperación queda en schema 4. También se comprueba rechazo de corrupción y versión futura. La composición real cubre article, report, book, letter y artículo de dos columnas, incluida una tabla continuada sin entradas duplicadas en su lista.

En la app instalada se pegó un rango TSV de 3 × 3 sobre una tabla de 2 × 2, se confirmó la expansión, un único ⌘Z y rehacer. El rango se suministró por el portapapeles de la prueba; no se ejecutaron Numbers ni Excel como aplicaciones de origen. Se reabrió el [documento de demostración](examples/Escritura-y-composicion-0.6.nab) mediante el panel nativo y se compuso en Editor + PDF. La captura [listas y PDF](screenshots/lists-pdf-0.6.jpg) muestra «Pérez et al. (2024)», ambas listas, sus páginas finales y las leyendas correspondientes. La captura [rango de tabla](screenshots/table-range-0.6.jpg) muestra la cuadrícula ampliada dentro del documento. Se inspeccionaron ambas imágenes en apariencia clara; esta entrega no añade una certificación visual de oscuro, ancho mínimo ni accesibilidad integral.

Se mantiene el diagnóstico de requisitos de 0.5.0 como evidencia histórica. Pandoc, SyncTeX, MathLive, SwiftMath, GRDB y el parser bibliográfico evaluado no se incorporaron en este lote.

## Validación 0.7.0 — 2 de noviembre de 2026

108 pruebas pasan con `NABERIUS_COMPOSE=1 ./script/test.sh`: 77 de núcleo y 31 de aplicación. La ida/vuelta real de SyncTeX se verifica con párrafos en páginas o columnas distintas, artículo, informe, carta, dos columnas y ZIP con entrada anidada. Se comprueban UUID, fuente ordinaria exportada, ausencia/corrupción del mapa, coordenadas inválidas y limpieza del mapa junto con su composición.

Las pruebas de sesión inyectan servicios independientes para comprobar selección correcta, contenido e historial intactos, bloqueo del PDF desactualizado, rechazo de un resultado de otra revisión o documento y sustitución del mapa al recomponer. La prueba PDFKit existente conserva ajuste a ventana y zoom manual; se prueba también la conversión entre coordenadas de SyncTeX y PDFKit.

En la app instalada se seleccionó el párrafo «El editor conserva la estructura…» y se localizó en el PDF con ⌥⌘J. Un ⌘-clic en «Resultados de ejemplo» seleccionó ese título en el editor. Con Automático desactivado, se añadió texto al ejemplo y se confirmó el bloqueo de los saltos; tras Actualizar, el PDF incluyó el texto y la localización volvió a funcionar. Desde el modo PDF, un ⌘-clic abrió Editor + PDF con el párrafo correcto seleccionado. Se deshizo la edición de prueba y se restauró Automático. Las capturas [ida](screenshots/synctex-forward-0.7.jpg) y [vuelta](screenshots/synctex-inverse-0.7.jpg) son de la ventana real en claro. No se certifican todas las clases, páginas rotadas, anchura mínima ni accesibilidad integral.


## Corrección local 0.7.1 — 4 de noviembre de 2026

Se añadieron siete pruebas Swift Testing de resumen, con variantes para macro/entorno y documento integrado/editorial. La batería final con `NABERIUS_COMPOSE=1 NABERIUS_BUILD_DIR=/tmp/naberius-build ./script/test.sh` pasó **115 pruebas: 77 del núcleo y 38 de la aplicación**. Registro en `test-results-0.7.1.txt`. Las nuevas composiciones del abstract usan `allowNetwork:false` y verifican el texto extraído del PDF, además de conservar el documento tras codificar/reabrir `.nab`.

Cobertura nueva: acceso al resumen con un objeto seleccionado o PDF visible; apertura real de Propiedades del documento; deshacer/rehacer; acentos, símbolos y saltos; sustitución de macro y entorno originales; independencia de resúmenes en inglés/francés; conservación explícita de un resumen sin correspondencia en la plantilla; rechazo de una edición dirigida a un campo inexistente. Una macro sintética no larga comprueba con Tectonic que los saltos se normalizan únicamente en la salida y permanecen en el `.nab`.

La primera ejecución de las pruebas nuevas detectó una preparación incorrecta del UndoManager del test: con agrupación automática deshabilitada se registraba una acción sin abrir un grupo. Se corrigió el fixture y las ejecuciones posteriores pasaron. No se atribuye ese fallo al uso normal de la app.

La comprobación de interfaz se realizó en la instalación de `/Applications/Naberius.app`, sobre un documento nuevo con la plantilla MECS ya instalada. Se abrió Resumen desde la barra, se sustituyó el texto por dos párrafos sintéticos y se guardó mediante el panel nativo en `/private/tmp/Naberius-0.7.1-Abstract-UI.nab`. La prueba encontró que la macro original de MECS rechaza párrafos literales. Tras corregir su generación, se reinstaló, reabrió la copia guardada y se accedió desde Documento → Resumen / Abstract…. Se confirmaron ambos párrafos, la explicación de presentación en un párrafo y el estado «PDF actualizado» con el texto nuevo visible en el PDF editorial. No se editaron documentos existentes del usuario. Los originales editoriales no se redistribuyen con esta evidencia.

El empaquetado final usa 0.7.1/build 9. Se verificó la firma ad hoc estricta de la extracción del ZIP y de ambas instalaciones (`/Applications` y `~/Applications`); las copias anteriores se respaldaron en una carpeta temporal. SHA-256 de `dist/Naberius.zip`: `9b1ee107c65b0f860442f7573b3c0924fa92594baae2a30ea2c2a287ace00653`. No hay notarización ni publicación de esta corrección en GitHub.

La revisión visual acredita el flujo descrito en apariencia clara, no una auditoría completa de accesibilidad ni de todas las plantillas. Los lotes de ecuaciones, tablas, diagnósticos y otras mejoras quedan pendientes en IMPROVEMENT_PLAN.md.

## Ecuaciones y tablas 0.8.0 (5 de noviembre de 2026)

La batería final `NABERIUS_COMPOSE=1 NABERIUS_BUILD_DIR=/tmp/naberius-build ./script/test.sh` pasó **134 pruebas** (92 de núcleo y 42 de aplicación). El registro local queda en `test-results-0.8.0.txt`. Las pruebas nuevas de fórmulas usan Tectonic con la caché local. Cubren fórmulas anidadas, matrices, líneas alineadas, integrales sin límites, preservación del esquema anterior, recuperación y referencias al copiar. El caso de tablas cubre conservar identificadores, ordenar, pegar después de un movimiento, deshacer y rechazar identificadores duplicados.

Una matriz de diez columnas reproducía un desborde de 168,83 pt en TeX. Tras la corrección se comprobó, con una plantilla integrada y una clase editorial sintética, que las matrices en bloque y en línea caben en la columna activa. Se verificaron los extremos y el número de la ecuación por sus coordenadas en el PDF, además del flujo de texto a la segunda columna. La prueba individual conserva la última celda de una matriz de diez columnas y TextKit ajusta la representación a un lienzo estrecho.

En la aplicación instalada se editó un numerador dentro de una matriz, se usaron Tab y ⇧Tab, y se guardó y reabrió la copia sintética. La prueba individual indicó «Prueba actualizada» con los recursos locales. En una tabla se verificó que el clic activa la celda y que ⌘⌃↑ mueve su fila, conservando la selección y el encabezado. El arrastre de filas y columnas quedó sin confirmar en la sesión de control de pantalla. En «Editor + PDF» se comprobó la vista de escritura a ancho de columna y la composición de las matrices en la primera columna con la segunda ocupada por texto. Las capturas de desarrollo en Claro y Oscuro muestran la matriz compuesta en el lienzo.

Se verificó la firma ad hoc estricta del ZIP extraído y de las dos instalaciones locales (0.8.0, build 10). SHA-256 de `dist/Naberius.zip` `b59322fdc756156d5f96d18ce3544e1b6654d22f78989144bd343a88cf18cc6a`.


## Página editable de dos columnas 0.8.1 (5 de noviembre de 2026)

Pasaron **135 pruebas** con `NABERIUS_COMPOSE=1 NABERIUS_BUILD_DIR=/tmp/naberius-build ./script/test.sh` (92 de núcleo y 43 de aplicación). La nueva prueba de AppKit verifica el flujo entre dos columnas, la edición en la segunda, la selección compartida y la navegación a otra página. En el binario instalado se comprobó la presencia de ambas columnas en Escritura y Editor + PDF, junto al resultado de LaTeX.

Se reprodujo el aviso `Could not locate a virtual/physical font for TFM "zptmcm7y"` con el símbolo ≤ y la clase IJISA original. Una preparación explícita de Tectonic incorporó `zptmcm7y.vf` a la caché local. La misma prueba compuso de nuevo con `--only-cached` y la app instalada mostró «PDF actualizado» al abrir la copia editorial guardada. El aviso identifica la fuente y remite al control de preparación en Configuración.

Se verificó la firma ad hoc estricta del ZIP extraído y de ambas instalaciones locales (0.8.1, build 11). SHA-256 del ZIP `16665795a12b152f9f3553ab1779d83334148596757fd96414e43a799e4c5673`.


## Estabilidad y recursos 0.8.2 (23 de noviembre de 2026)

La batería con `NABERIUS_COMPOSE=1 NABERIUS_BUILD_DIR=/tmp/naberius-build ./script/test.sh` pasó **144 pruebas** (94 de núcleo y 50 de aplicación). Tras ajustar el texto de recuperación al botón actual, pasaron las siete pruebas de diagnóstico y preparación afectadas. El registro de ambas ejecuciones está en `test-results-0.8.2.txt`.

Las regresiones de AppKit comprueban eliminación de páginas sobrantes, selección compartida, edición en la segunda columna, deshacer/rehacer, ida y vuelta por archivo y alternancia con el lienzo continuo. Una tabla alta conserva el acceso al texto posterior. Los movimientos nativos de columnas mantienen la celda activa y revierten el orden completo en una transacción. Las acciones de fila protegen el encabezado.

La preparación explícita compone el documento con descargas permitidas, prepara en una copia las estructuras matemáticas habituales de la plantilla y su vista previa individual, y vuelve a componer el documento con `allowNetwork:false`. Las pruebas de sesión cubren repetición del botón, error, conservación del último PDF, edición concurrente, cancelación y cambio de documento. Un error de sintaxis o una clase editorial ausente se distingue de los recursos preparables.

Se verificó el flujo real con la copia de prueba IJISA conservada en `.local-template-review`. Generó una página usando solo la caché local tras la preparación, y los bytes del archivo de entrada se conservaron. El motor actual es Tectonic 0.17.0, detectado en el runtime de Codex. La detección antigua apuntaba a un ejecutable que ya no estaba dentro de ChatGPT.

La referencia de interacción sigue el análisis de Typora 1.14.15 documentado en `docs/research/TYPORA_REVIEW.md`, con controles junto al contenido y recuperación desde el aviso. CUA falló antes de iniciar Naberius porque la sesión incluye una raíz escribible con un componente simbólico. Adjuntar la ruta directa del proyecto no eliminó ese error de entorno. La verificación visual actual y el arrastre físico quedan pendientes. La revisión independiente de código corrigió una instrucción que aún mencionaba el botón antiguo. La revisión visual de Impeccable quedó en `recapture` por esa ausencia de capturas.

Se restauró `/Applications/Naberius.app` y se actualizó `~/Applications/Naberius.app` a 0.8.2, build 12. La copia anterior del usuario quedó respaldada en una carpeta temporal. Se verificaron las firmas ad hoc estrictas de ambas instalaciones y del ZIP extraído. SHA-256 de `dist/Naberius.zip` `b35b1e89257c0f069d847400136ad3f0277739f7c818a72fb499132027ba6af7`.


## Revisión local — 23 de noviembre de 2026, 0.9.0

La batería completa con `NABERIUS_COMPOSE=1` pasó 101 pruebas de núcleo y 54 de aplicación; la prueba optativa de capturas se omitió en esa ejecución. Después de centralizar la solicitud de edición bibliográfica para cancelarla al cambiar de documento, pasaron nuevamente las siete pruebas del núcleo y cinco de sesión afectadas, incluida una nueva regresión. En total hay 156 pruebas funcionales verificadas. La captura optativa pasó por separado. Los registros completos están en `test-results-0.9.0.txt`.

Las reglas locales comprueban objetos ausentes, referencias cruzadas y citas rotas, imágenes sin recurso, campos bibliográficos acotados y posibles duplicados. Se probaron obras anónimas, autores institucionales y fuentes sin DOI/año, sin exigir datos fabricados. Se conservan ambos registros de un posible duplicado y se identifican los avisos históricos de importación.

Tectonic real reprodujo un desborde y un fallo causado dentro de una ecuación de un bloque generado. Los diagnósticos retuvieron su UUID antes de eliminar temporales; una ubicación de la plantilla principal no se convirtió en un párrafo ficticio. La extracción usa el registro completo antes de acotar el texto conservado en un fallo. Las pruebas de sesión verifican selección del adjunto nativo exacto, invalidación tras editar/deshacer, resultados que terminan después de editar, cancelación al cambiar de documento y conservación del último PDF válido. El guardado de una referencia conserva su identidad y no puede escribir en otro documento.

Se añadieron nueve renders programáticos de NSHostingView en `docs/review`, con su procedencia, tamaños y reproducción en `EVIDENCE.json`. Incluyen claro/oscuro, ventana mínima de 940 × 640 puntos, Editor + PDF, avisos TeX con/sin ubicación, resultados anteriores y formulario bibliográfico. Las capturas de composición usan un fixture sintético declarado; las pruebas de Tectonic real son evidencia separada. El formulario se renderiza a partir de la solicitud producida por la navegación, no como captura de una hoja adjunta mediante interacción física. La revisión independiente de Impeccable terminó en `ship` al alcance de render nativo, revisión estática y pruebas suministradas. No certifica ratón/teclado físicos, presentación real de la hoja ni VoiceOver. El control CUA de esta sesión conserva el bloqueo de raíz simbólica descrito anteriormente.

Se actualizaron `/Applications/Naberius.app` y `~/Applications/Naberius.app` a 0.9.0, build 13, con copias previas en `/tmp/Naberius-090-install-_t_2xnq5`. Las dos firmas ad hoc y el ZIP extraído se verificaron con `codesign --verify --deep --strict`, y los binarios instalados coinciden con el paquete. SHA-256 de `dist/Naberius.zip`: `d3c54ce700bc8c8f9f6ec5991f4c061e6721789b951d7e132d383e3c972118e2`. La verificación se realizó localmente. La publicación del código no implica una nueva descarga empaquetada en GitHub Releases.


## Diagnósticos y control de composición — 29 de noviembre de 2026, 0.9.1

Se estudió el código de Overleaf en el commit documentado en `research/OVERLEAF_REVIEW.md`, sin ejecutar el original ni introducir sus servicios. La adaptación es propia en Swift y no cambia el formato `.nab`, la composición no confiable, el aislamiento editorial ni las acciones explícitas de red.

`NABERIUS_COMPOSE=1 NABERIUS_BUILD_DIR=/tmp/naberius-build ./script/test.sh` pasó 108 pruebas de núcleo y 55 de aplicación ejecutadas, con la prueba optativa de capturas omitida: 163 pruebas funcionales. Después se repitieron las cinco pruebas de sesión al reforzar la comprobación de que un fallo cuyo registro solo trae avisos también muestre un error. Registros en `test-results-0.9.1.txt`.

Las siete pruebas nuevas cubren contexto multilínea de paquetes/fuentes, espaciado Underfull, prioridad de errores fatales, rutas entre comillas, separación de mensajes iguales en archivos distintos, eliminación de ecos de pasadas, texto corriente que no debe diagnosticarse, tiempo agotado con registro parcial y cancelación explícita. El tiempo agotado se prueba con un proceso sintético propio y un registro TeX parcial preparado; no se presenta como un Tectonic real colgado. En la primera ejecución, el fixture esperaba salida del proceso antes de 0,2 segundos y falló porque macOS aún no la había emitido. Se eliminó esa suposición de arranque: la prueba de conservación usa un registro parcial existente y la de cancelación espera la señal de inicio del proceso. La batería completa posterior pasó.

Las pruebas reales de Tectonic existentes vuelven a comprobar desborde, fallo de composición y asociación con UUID de bloque. Los archivos editoriales y las rutas que no figuran en el mapa no obtienen un destino inventado. La revisión de sesión conserva el último PDF válido y la invalidez de resultados anteriores tras editar. No se afirma equivalencia visual con Overleaf ni un nuevo recorrido físico de interfaz: esta entrega cambia la interpretación del registro y el control del proceso, conservando las vistas nativas existentes.

El paquete 0.9.1, build 14, se generó con `--build-only`. Se verificaron estrictamente las firmas ad hoc del ZIP extraído y de `/Applications/Naberius.app`; los binarios coinciden. La copia 0.9.0 anterior se retiró a la Papelera y no se creó una segunda instalación en `~/Applications`. SHA-256 del ZIP: `18992b3de228b64510f66cd1b7130df2a4878ca610570741705cceac60b132dd`. La entrega está instalada localmente.


## Vista rápida y herramientas matemáticas — 30 de noviembre de 2026, 0.10.0

La primera implementación N1/N2 usa SwiftMath fijado a `dc079d84dfdc2f782a124c1506d025ed15967f4e`. El piloto aislado comprobó fracciones, raíces, sumas, integrales, matrices, alineación y rechazo de comandos no admitidos. La integración no ejecuta TeX al escribir: calcula imágenes nativas en un actor serial, con pausa cancelable de 80 ms y caché acotada. La prueba Tectonic y la composición editorial permanecen bajo su flujo existente.

La batería completa con `NABERIUS_COMPOSE=1` pasó 113 pruebas de núcleo y 60 de aplicación ejecutadas; las dos pruebas optativas de capturas se omitieron en esa ejecución. Son 173 pruebas funcionales. Las pruebas nuevas cubren búsqueda por nombres, caracteres y comandos, inserción anidada, todos los símbolos/fragmentos del catálogo, persistencia de preferencias, descarte de entradas inválidas, caché, cancelación, UUID/cursor, deshacer/rehacer y composición real tras guardar/reabrir. Una expectativa inicial asumía que el esquema de un documento heredado no subiría de 1 a 5; se corrigió para reconocer la promoción matemática ya existente. No se introdujo un esquema nuevo. La repetición y la batería completa pasaron. Registros en `test-results-0.10.0.txt`.

Ocho renders NSHostingView en `docs/math-tools` muestran el editor claro/oscuro, la expresión no admitida, búsqueda, favoritos, vacío y la prueba LaTeX. La prueba procede del motor real; los demás documentos son fixtures. Se corrigió la etiqueta estrecha del selector antes de la recaptura final. La revisión independiente de Impeccable terminó en `ship` al alcance de render y código aportados; el documentador confirmó la continuidad de marca. No se ejecutó detector web ni se reescribió el registro histórico de DESIGN.md.

En Apple M1/8 GiB, 50 renderizados de PNG con fuente caliente en Debug dieron mediana 1.86 ms y p95 3.09 ms. La caché terminó con 32 entradas y 110547 bytes codificados. La primera fórmula del piloto inicial tardó 93,36 ms. Un proceso piloto aislado completo alcanzó 30.818.304 bytes de residencia máxima; no es el coste incremental de Naberius. Estos datos no miden escritura sostenida, energía ni todas las expresiones posibles.

Se copió el renderizador piloto a un bundle aislado con su fuente empaquetada, se ocultó temporalmente el bundle original de compilación y se denegó la red con el sandbox del sistema. Las cinco familias matemáticas principales generaron imagen. La primera validación del arnés esperaba JSON puro y encontró mensajes diagnósticos de registro de fuentes; se separó el resultado JSON y se verificó la salida. No fue un fallo del renderizador. El registro validado está en `docs/math-tools/offline-probe.json`.

El control físico de pantalla se intentó de nuevo y falló antes de acceder a la app: la raíz escribible `/Users/sebastian/Desktop/Mis Documentos/CODEX/Aplicaciones_mias` contiene un componente simbólico que el executor Seatbelt no admite. No se pidió desbloquear la pantalla porque el error es de configuración de la sesión. La interacción física de los popovers y el recorrido completo de teclado siguen pendientes; no se confunden con los renders programáticos.

El empaquetado copia todos los bundles de recursos y conserva los avisos de SwiftMath. Se ajustó el permiso de escritura del bundle temporal para limpiar atributos de recursos originalmente de solo lectura antes de firmar. ZIP extraído e instalación se verificaron con firma ad hoc estricta, fuentes empaquetadas y binarios idénticos. Se instaló únicamente `/Applications/Naberius.app`, 0.10.0 build 15, y se retiró la 0.9.1 anterior a la Papelera. SHA-256 del ZIP: `099fba4e0b43d2b4d4cdd3e684eed4d189375630cccc10b463b32b926d38f29f`.


## Ayuda de ancho de ecuaciones — 30 de noviembre de 2026, 0.11.0 local

`NABERIUS_COMPOSE=1 NABERIUS_BUILD_DIR=/tmp/naberius-build ./script/test.sh` pasó 119 pruebas de núcleo y 64 de aplicación ejecutadas: **183 funcionales**. El informe App enumera 67, incluidas tres capturas optativas omitidas. No se cuentan esas omisiones como pruebas ejecutadas. La captura N3 optativa se ejecutó por separado y pasó. Registros íntegros en `test-results-0.11.0.txt`.

Las diez pruebas funcionales nuevas cubren propuestas y conservación de tokens/subárboles, agrupaciones y signos científicos, rechazo de entradas ambiguas, geometría, lectura acotada de medidas, identidad/cursor/referencias, un deshacer/rehacer, guardado/reapertura, propuestas anteriores y cambio explícito de línea a bloque. La medida exacta solo se ofrece para el PDF actual; cambiar el documento o tamaño la invalida. La prueba parametrizada Tectonic verifica una columna, dos columnas y una plantilla ZIP de dos columnas, número único, referencia y matriz de diez filas, sin red ni `Overfull \hbox`.

Una primera ejecución del fixture TeX omitía promover su documento sintético al esquema 5 y fue rechazada por la validación existente antes de invocar el motor. Se corrigió el fixture con `minimumSchemaVersion`, como hace la sesión real. Las repeticiones focalizadas y la batería final pasaron.

Se inspeccionaron dos rondas nativas; el ajuste entre rondas fue permitir varias líneas a la leyenda explicativa. `docs/equation-width/` conserva nueve PNG NSHostingView, seis PDF de antes/después, tres medidas JSON y cuatro páginas rasterizadas. No son capturas de clics/popovers físicos. El control CUA conserva el bloqueo técnico por una raíz de trabajo enlazada, descrito en la entrega anterior; no se alteró la seguridad del sistema ni se pidieron nuevos desbloqueos. Las zonas idénticas pueden verse omitidas por la representación incremental de imágenes de la herramienta: un sondeo del bitmap confirmó la cabecera de `measured-width.png` y el texto de `distributed-2-page.png`.

En dos columnas, el ancho disponible medido fue 189,9923 pt: la fórmula original de 320,80669 pt se reducía al 59,22 %. La propuesta de tres líneas mide 115,56438 pt y cabe al 100 %. En la clase importada se midieron 183,94 pt disponibles y mejora del 57,34 % al 100 %. No se extrapola esa medida a otras revistas. La composición completa sigue usando la clase original. [Uso y límites](EQUATION_WIDTH.md).

La revisión independiente de Impeccable emitió **ship**, sin cambios materiales requeridos, al alcance de las nueve vistas nativas, cuatro páginas PDF, código y registros suministrados. No ejecutó pruebas ni certificó interacción física. El documentador contrasta la ampliación con el sistema nativo existente; los registros históricos de diseño se conservan.

El paquete se generó con `--build-only`, se extrajo y verificó mediante firma ad hoc estricta, versión 0.11.0 build 16, licencia y 12 fuentes OTF de SwiftMath. SHA-256 ZIP: `ca267ce4fa8a40b52fbf28976c7a49c47035aceb976bd6f13ca31f61b0b72f04`. Se instaló una sola copia activa en `/Applications/Naberius.app`, sin ningún proceso Naberius abierto. La 0.10.0 anterior se movió a la Papelera con opción de restauración; binario instalado y paquete coinciden byte a byte. La entrega permanece local, sin push ni Release.


## Motor autónomo y catálogo — 30 de noviembre de 2026, 0.12.0 local

La ejecución final `NABERIUS_COMPOSE=1`, con fixture editorial y capturas runtime activados, pasó 126 pruebas Core y 71 App declaradas; 125 y68 ejecutadas, 1 y 3 omitidas. Son 191 funcionales regulares, más un ensayo editorial de cinco formatos y una captura de desarrollo. Registros íntegros en `test-results-0.12.0.txt`. La repetición adicional con caché vacía pasó 125 Core y 71 App declaradas, incluido el ensayo de descarga y PDF posterior sin red.

Se probaron arquitectura/formato de ejecutables, identidad y versión reales, caché ligada a plantilla/motor/recursos/revisión del probe, PDF corrupto, conservación del documento activo/selección/deshacer y cambio de plantilla durante la última suspensión de publicación. El revisor independiente detectó esa carrera; la prueba con continuación controlada cubre las rutas de carga y generación. La corrección recibió `ship` limitado.

El documentador detectó α/β sin glifo en celdas del primer probe. Se corrigió a Alfa/Beta en texto, conservando griego en matemática, se incrementó la revisión del probe y se añadieron avisos explícitos a los PDF exitosos. Una prueba real inyecta un glifo ausente y exige PDF, registro Missing character y aviso visible; otra verifica texto e invalidación de la clave anterior. El revisor final alcanzó su límite de uso: este ajuste recibió revisión manual de sustitución, sin atribuirle aprobación independiente. Ver `runtime-catalog/verdict-probe2-manual.md`.

Primer ensayo limpio: recursos ausentes, preparación 214,654s y PDF offline 0,754s; ciclo completo 215,858s. El segundo ensayo del motor final con caché vacía también pasó, dentro de una suite Core de 177,495s. Son mediciones de desarrollo en M1, dependientes de red y caché; no una instalación física en otro equipo. Las evidencias clean-cache antiguas corresponden al probe1 y conservan sus avisos; los PDF/miniaturas finales usan probe2.

Springer, IEEE, JIMIS y MECS generaron PDF con sus originales intactos; los avisos se indican en el detalle y registro. CJS sigue sin cjs-rcs-article.cls y se reporta como fallo, sin sustituir su clase ni inventar compatibilidad. Los paquetes originales no se incorporan a Git.

La prueba de paquete extrajo el ZIP, verificó firma ad hoc estricta, manifiesto y motor arm64, bibliotecas del sistema y avisos incluidos. Una copia de la app con ejecutable de diagnóstico `script/runtime_probe.swift` generó PDF usando únicamente el motor de sus Resources, con PATH mínimo y CODEX_TECTONIC_PATH ausente; declaró bundled=true. Se denegó red en el sistema operativo. Alterar el manifiesto fue rechazado antes de componer. Se corrigieron comparación de URL y rutas físicas/alias del ejecutable para que la comprobación y el perfil funcionen también desde un bundle temporal.

Instalación final única en `/Applications/Naberius.app`, 0.12.0 build 17; 0.11.0 retirada a Papelera con restauración prevista. App, motor y manifiesto coinciden byte a byte con el paquete; firma estricta válida. SHA-256 ZIP: `bfbda12e0b18113969b7e4d49bf3923b91aa081087b7224bbe333ca2f45dee7e`. 946 claves españolas comprobadas, diff sin errores. CI prepara expresamente la descarga fijada antes de empaquetar. Sin push ni Release en esta entrega. La verificación física de interfaz y otro Mac, Developer ID y notarización permanecen pendientes.

## 0.13.0 — cierre del 1 de diciembre de 2026

`NABERIUS_COMPOSE=1`, catálogo editorial local y dos escenarios de captura activados: 136 pruebas Core declaradas (135 ejecutadas, una preparación de caché vacía optativa omitida); 78 App declaradas (74 ejecutadas, cuatro capturas de otros lotes omitidas). **209 ejecutadas, todas aprobadas:** 206 funcionales, un catálogo editorial y dos capturas nativas. [Registro completo](../test-results-0.13.0.txt). El ensayo de caché vacía de 0.12.0 conserva su evidencia histórica; no se repitió sin motivo.

Se comprueban schema 6 y diario con alta/borrado de notas, compatibilidad del campo opcional, deshacer, historial de copias con recursos/referencias y recuperación del trabajo anterior, retención/corrupción, conteos Unicode, Markdown trasladado y puntuación literal, ZIP con hashes y composición real del ZIP movido sin red, y anotaciones PDF estándar sin modificar el original. Las guardas del seguimiento de escritura no sustituyen una prueba física del cursor.

Las 16 capturas son renders nativos con datos sintéticos en Aqua/Dark Aqua, no certificación física, de VoiceOver o de paneles del sistema. La revisión independiente emitió `ship` al alcance del código y estos renders; su pase final puntuó resueltos los dos hallazgos de Markdown e historial dañado. [Evidencia](writing-tools/README.md) · [Revisión](writing-tools/review.md) · [Cierre de hallazgos](writing-tools/fix-verdict.md).

Paquete optimizado `release`, 0.13.0 build 18, firmado ad hoc y comprobado con `codesign --verify --deep --strict`. SHA-256 del ZIP: `3dfab99d3d5cd9ed32e0eba45808f0707d424c5943209bf69a4327228da38bbe`. Un auxiliar de desarrollo enlazado contra el Core optimizado se ejecutó como binario de una **copia** del bundle con entorno limpio y `PATH=/usr/bin:/bin`: identificó el Tectonic incluido y compuso PDF con red denegada. El auxiliar no se distribuye como funcionalidad. [Identidad del paquete](writing-tools/package-verification.json) · [PDF de comprobación](writing-tools/bundled-engine.pdf).

Instalación verificada en `/Applications/Naberius.app`, única copia activa. La anterior 0.12.0 quedó en la Papelera. Se compararon byte a byte ejecutable, motor y manifiesto con el ZIP extraído. Continúan pendientes instalación en otro Mac, Developer ID/notarización y recorrido físico integral; accesibilidad integral aplazada por decisión del usuario.

## 0.13.1 — 23 de diciembre de 2026

Validación del ref limpio `8dd7dffc425bd344cb5a452980757295c04d2340` con `NABERIUS_COMPOSE=1` y el motor local incluido ya instalado. Core: 145 pruebas declaradas, 143 ejecutadas y dos optativas omitidas. App: 84 declaradas, 78 ejecutadas y seis capturas optativas omitidas. **221 pruebas funcionales ejecutadas, todas aprobadas**; ocho omisiones optativas. [Registro completo](../test-results-0.13.1.txt).

Incluye la nueva cobertura de autores formados por delimitadores, numeración de ecuaciones en línea/bloque, identidad de párrafos vacíos y multilínea, anclas de notas al aplicar estilos y deshacer, recuperación al volver a Inicio y al salir, reintento tras reparar el almacenamiento, restauración sin documentos fantasma y cancelación de exportaciones. Las integraciones Tectonic/SyncTeX siguen produciendo PDF real. La revisión independiente, las mediciones y la prueba de mutación se conservan en [quality](quality/README.md).

La versión actual conserva las capturas de 0.13.0 porque la corrección no rediseña la interfaz. Las pruebas automáticas y las vistas sintéticas no sustituyen un recorrido físico completo ni una auditoría de accesibilidad. La firma sigue siendo ad hoc; Developer ID, notarización e instalación en otro Mac permanecen pendientes.

### Paquete e instalación 0.13.1

El ZIP optimizado pasó la firma ad hoc estricta, versión 0.13.1/build 19, mínimo macOS 14 y arquitectura arm64. El motor y el ejecutable enlazan bibliotecas del sistema. SHA-256: `6fabd6baca706045b2925b9b4c53fff803d8b76b11b8ed63efc74459a13766a4`. Un auxiliar enlazado contra el Core optimizado se ejecutó como binario de una **copia** del paquete extraído, con entorno limpio y `PATH=/usr/bin:/bin`. Identificó Tectonic 0.17.0 incluido, comprobó su identidad y compuso un PDF de 13414 bytes con red denegada por el sistema. El auxiliar no se distribuye en la app.

Se instaló en `/Applications/Naberius.app` mediante el instalador transaccional, sin terminar ningún proceso del usuario. Ejecutable, motor y manifiesto instalados coinciden byte a byte con el ZIP verificado; la firma estricta vuelve a pasar. No hay una segunda app en `~/Applications` ni en la raíz del proyecto. La 0.13.0 anterior se movió a la Papelera; su ZIP público y código fuente permanecen en `Version-anterior/`, excluido de Git. [Verificación estructurada de la entrega](releases/0.13.1.json).
