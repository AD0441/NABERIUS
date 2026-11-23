# Typora: ideas para una escritura académica más fluida

Revisión del 4 de noviembre de 2026. Objetivo: identificar mejoras para Naberius manteniendo procesamiento local, interfaz simple y composición real con LaTeX. Base de comparación: Naberius 0.7.0, commit `68941f9d5cd3a0fa8fbab5f363bead3a0b392406`.

## Conclusión

La aportación más útil de Typora es la continuidad entre escribir, editar un objeto y volver a verlo representado en el mismo documento. Para Naberius interesa mejorar esa interacción sobre su modelo semántico y su editor nativo. No hace falta convertir la aplicación en un editor Markdown ni incorporar IA para estas mejoras.

La prueba en pantalla confirmó títulos, énfasis, tablas y una ecuación que combina matriz 2 × 2, fracción y raíz. La matemática de Typora usa MathJax, según la documentación y la configuración empaquetadas. Esta representación no demuestra que el documento se haya compuesto con un motor TeX ni que coincida con el PDF de una revista. Naberius debe conservar Tectonic y la plantilla editorial como referencia de su PDF final.

## Método y alcance

- Artefacto indicado por el usuario: `/Users/sebastian/Desktop/Typora.app`, versión **1.14.15**, build **7789**, identificador `abnerworks.Typora`.
- Se leyeron el manifiesto, dependencias enlazadas, HTML, documentación, localizaciones y fragmentos concretos del JavaScript/CSS distribuido. No se decompiló el ejecutable ni se hizo un análisis completo del bundle minificado.
- REA no ofrecía herramientas conectadas. `rea`, `node`, `npm`, `bun` y `deno` no estaban disponibles en el PATH de la shell; tampoco se encontraron los lanzadores Node/REA comprobados en `/opt/homebrew/bin`, `/usr/local/bin` y `~/.local/bin`. No se instaló software ni se modificó la configuración para resolverlo. La comprobación acotada del archivo local de configuración no encontró una sección MCP cuyo nombre contuviera `rea`.
- Se aplicó el flujo de preguntas, identidad, evidencia y límites de la skill, mediante inspección ordinaria de archivos y CUA. **Los identificadores TY de este documento son un registro local, no Evidence IDs de REA.**
- La prueba de interfaz utilizó texto sintético en una ventana inicialmente vacía y sin título. No se editaron documentos existentes. Al intentar abrir la edición de la fórmula, CUA devolvió `noWindowsAvailable`; esa interacción y las pruebas de arrastre/foco quedaron sin confirmar. No se atribuye la causa a un bloqueo del Mac.
- No se midieron RAM, CPU, energía ni latencia. Tampoco se verificaron exportación, tráfico de red, funcionamiento completamente desconectado o todos los comportamientos del editor.
- No se incorporaron código, temas, iconos ni recursos de Typora a Naberius. No hay cambios de aplicación ni publicación en GitHub como parte de esta revisión.

Las identidades SHA-256 y los límites se conservan en [TYPORA_EVIDENCE.json](TYPORA_EVIDENCE.json).

## Registro de hallazgos

Las rutas relativas de Typora parten de `Contents/Resources/TypeMark/`. Las posiciones del JavaScript minificado son índices de caracteres del texto UTF-8 decodificado, desde cero; no son offsets de bytes ni direcciones de procedimientos nativos.

| ID | Observación | Evidencia y límite |
| --- | --- | --- |
| TY-01 | Versión y plataforma de esta copia | `Contents/Info.plist`: versión 1.14.15/build 7789. `otool -L` del ejecutable muestra Cocoa, AppKit, WebKit y PDFKit en arm64 y x86_64. `index.html:27–67` declara un puente con `window.webkit`. Son observaciones estáticas; no constituyen una auditoría completa de arquitectura. |
| TY-02 | Una sola superficie alterna representación y fuente | `Docs/Quick Start.md:7–11` describe ocultación contextual de marcas. En CUA se verificaron títulos/énfasis/tablas representados, la entrada a Modo código fuente y el regreso conservando el contenido de prueba. |
| TY-03 | Fórmulas mediante TeX y MathJax | `Docs/Markdown Reference.md:102–130`; `index.html:606–724` configura y carga MathJax desde un archivo local. `appsrc/main.js`, índice 107701, contiene una ruta que invoca `MathJax.tex2svgPromise` para matemática en línea y conserva un resultado SVG en caché. La prueba visual confirmó la fórmula en bloque con matriz/fracción/raíz; no establece que esa fórmula concreta recorriese la ruta de código en línea inspeccionada. No se rastreó todo el motor. |
| TY-04 | Controles de tabla ligados a la tabla activa | `Docs/Table Editing.md:32–70` documenta inserción/eliminación relativas a la fila o celda, alineación por columna y arrastre. `appsrc/main.js`, índice 823196, construye una barra de tabla contextual. Se verificó representación de la tabla en pantalla; no la edición por celda ni el arrastre en ejecución. |
| TY-05 | Foco y máquina de escribir son opciones diferenciadas | El menú Visualización observado ofrece Modo sin distracciones y Modo máquina de escribir. `appsrc/main.js`, índice 1675549, contiene configuración de espacio superior/inferior y desplazamiento para este último; `style/base-control.css`, índice 40451, contiene reglas de atenuación de bloques fuera del foco. No se activaron para comprobar su comportamiento ni se alteraron preferencias globales. |
| TY-06 | Conteo discreto, con selección | `Docs/Quick Start.md:54–56` documenta conteo detallado y del texto seleccionado. Es evidencia documental, no una medición en ejecución. |
| TY-07 | Imágenes portables y conversión opcional | `Docs/Use Images in Typora.md:16–70` documenta arrastre, pegado y rutas relativas. `Docs/Install and Use Pandoc.md:11–13,51,73–81` declara conversión opcional mediante Pandoc, un modelo intermedio y diferencias de estilo. No se ejecutó Pandoc ni se verificó una exportación. |
| TY-08 | El formato del portapapeles afecta el resultado | En la primera prueba, el pegado con formato Markdown produjo títulos y tabla pero dejó el bloque matemático convertido en texto en una línea. Al introducir texto plano en Modo código fuente se conservaron los delimitadores y saltos; al volver a la representación se mostró la fórmula. Es una observación de este procedimiento de CUA, no un defecto general demostrado de Typora. |

La ayuda empaquetada contiene textos de épocas distintas: `Quick Start.md:82` menciona solo PDF/HTML, mientras el documento sobre Pandoc describe otros formatos. Por eso no se usa una frase aislada de la ayuda para establecer el catálogo exhaustivo de funciones de la versión actual.

## Qué cambia respecto a lo que Naberius ya tiene

| Área | Base existente en Naberius | Mejora concreta propuesta |
| --- | --- | --- |
| Matemática | `Sources/NaberiusCore/Document.swift:38–56` contiene operaciones planas y campos de texto. `Sources/Naberius/InspectorView.swift:74–87` ofrece edición visual y composición de prueba; `Session.swift:464–478` conserva imágenes de ecuaciones compuestas. | Modelo de expresiones anidadas y matrices. Abrir sus controles junto a la fórmula y regresar al párrafo conservando cursor/selección. Mantener código TeX como opción avanzada, según EQ-06; no imponerlo para escribir. |
| Tablas | `Sources/Naberius/InlineTableEditor.swift` ya tiene cuadrícula en el documento, barra, Tab/⇧Tab/Intro/Esc, pegado de rangos y deshacer. Sus botones añaden o quitan al final, y `allowsColumnReordering` está desactivado. | Insertar/quitar respecto a la fila/columna activa; mover filas/columnas preservando UUID, encabezado, contenido y un solo deshacer por acción. No presentar la barra contextual como una función totalmente ausente. |
| Concentración | `Sources/Naberius/WorkspaceView.swift` y `NaberiusApp.swift` ya permiten ocultar paneles. | Máquina de escribir opcional: mantener el cursor en una franja estable, sin saltos al seleccionar, usar teclas de navegación, editar tablas o alternar PDF. Atenuar párrafos queda como experimento secundario, con contraste legible. |
| Conteo | `WorkspaceView.swift:131` muestra palabras del documento; TXT-08 figura parcial. | Conteo de selección y caracteres en un pequeño detalle desplegable, sin indicadores permanentes adicionales. |
| Intercambio | `.nab` portable, imágenes incorporadas y exportación TeX/PDF ya existen. DOCX y Markdown siguen pendientes. | Exportar Markdown desde el modelo semántico con imágenes en una carpeta local y enlaces relativos; informar qué citas, numeraciones o detalles editoriales pierden equivalencia. Evaluar DOCX por separado, con conversión local bajo demanda. |

## Orden de implementación recomendado

1. **Ecuaciones anidadas y matrices, con edición contextual.** Resuelve el límite funcional más claro. Conservar el modelo anterior al abrir documentos y añadir migración/versionado y pruebas de ida y vuelta. Componer las pruebas con el motor real. El parecido visual nunca debe usarse como evidencia de compatibilidad editorial.
2. **Operaciones de tabla en la posición activa.** Empezar por insertar, eliminar y mover mediante acciones nativas de teclado/menú; añadir arrastre cuando las mismas operaciones estén verificadas. Así se evita que el gesto sea el único acceso a una capacidad.
3. **Escritura estable y detalles discretos.** Añadir máquina de escribir y conteo de selección como opciones, aprovechando el modo concentración actual. Medir respuesta y energía antes de afirmar mejoras de rendimiento.
4. **Markdown portable.** Prioridad posterior a completar la escritura académica; no cambiar `.nab` como formato principal ni exigir instalaciones para la edición normal. La eventual conversión DOCX requiere una decisión propia sobre dependencia y fidelidad.

## Decisión técnica

No añadiría MathJax solo para imitar la apariencia de Typora. Naberius ya genera imágenes de ecuaciones con Tectonic: primero conviene mejorar su editor, el momento de composición y la reutilización de resultados. Una previsualización alternativa solo se justificaría después de demostrar una necesidad de respuesta que el enfoque actual no resuelva, con todos sus recursos locales y límites explícitos frente al motor final.

Los controles nativos se pueden implementar con SwiftUI/AppKit sobre los UUID y operaciones del documento. La composición y la exportación deben seguir siendo cancelables y quedar fuera del hilo principal. No compilar por cada pulsación. El comportamiento de edición y el PDF final son responsabilidades relacionadas, con pruebas propias.

## Preguntas al cierre

- **Respondidas:** identidad del artefacto; cómo se declara y se observó la escritura representada; mecanismo matemático documentado/estático; mejoras que no duplican la base de Naberius.
- **Parcialmente respondidas:** tablas, foco/máquina de escribir e intercambio, por documentación/código y observación limitada de menú/tabla.
- **Sin resolver:** edición contextual de fórmula en ejecución, arrastre, exportación real, rendimiento y prueba sin conexión. No son capacidades certificadas por este análisis.

Esta revisión propone mejoras. No las marca como implementadas en STATUS ni altera la lista de requisitos aceptada.
