# Evidencia de ayuda para fórmulas anchas

N3, 0.11.0 local, 30 de noviembre de 2026. [Uso, conservación y límites](../EQUATION_WIDTH.md). Es una extensión de las superficies SwiftUI/AppKit existentes, con controles compactos, colores semánticos y la identidad de familia conservada.

## Origen y generación

Los fixtures se generaron en macOS con las vistas y el compositor reales del proyecto. `Tests/NaberiusAppTests/EquationWidthEvidenceTests.swift` aloja las vistas en `NSHostingView`, aplica Aqua o Dark Aqua y guarda el bitmap mediante `cacheDisplay`. Son estados preparados por código dentro de ventanas de desarrollo, no fotografías de una interacción física. `measured-width.png` se genera después de componer el documento completo con Tectonic; las propuestas mantienen su estimación orientativa.

`Tests/NaberiusCoreTests/EquationWidthCompositionTests.swift` genera los seis PDF con Tectonic sin red y guarda tres JSON de medidas tomadas de la composición. Los escenarios son: 1, artículo de una columna; 2, artículo integrado de dos columnas; 3, plantilla ZIP sintética de dos columnas con su clase/configuración conservada. Cada caso contiene fórmula, referencia y una matriz de diez filas. El documento se serializa y reabre antes de componer la distribución de tres líneas. La activación optativa usa `NABERIUS_COMPOSE=1` y `NABERIUS_WIDTH_CAPTURE_DIR`; el script de pruebas del proyecto conserva esa configuración. La documentación de cierre no regeneró los archivos ni ejecutó nuevas compilaciones.

Las cuatro páginas PNG son rasterizaciones con Poppler de la primera página de los PDF indicados, con lado mayor de 1200 píxeles. No representan el chrome ni los mosaicos de PDFKit.

| Archivos | Procedencia y estado mostrado |
| --- | --- |
| `wide-light.png`, `wide-dark.png` | Editor real con fórmula ancha y guía orientativa, en ambas apariencias |
| `options-light.png`, `options-dark.png` | Opciones reales, propuesta alineada de tres líneas seleccionada |
| `options-stale.png` | Documento cambiado tras abrir las opciones; aplicación deshabilitada |
| `options-no-split.png` | Estructura sin separaciones seguras y alternativa de edición manual |
| `options-still-wide.png` | Término indivisible ancho; la propuesta conserva el aviso de reducción |
| `inline-fit.png` | Fórmula en línea, con acción explícita para pasar a bloque |
| `measured-width.png` | Medida de ancho procedente del PDF completo actual |
| `original-{1,2,3}.pdf`, `distributed-{1,2,3}.pdf` | Composición real anterior y posterior de cada escenario |
| `measurement-{1,2,3}.json` | Ancho natural original/distribuido, ancho disponible y escala de cada escenario |
| `original-2-page.png` | Primera página de `original-2.pdf` |
| `distributed-{1,2,3}-page.png` | Primera página del PDF distribuido correspondiente |

Inventario comprobado: **13 PNG** (nueve vistas nativas y cuatro páginas PDF), **seis PDF** y **tres JSON**. Los trece PNG de `.impeccable/review/equation-width/` coinciden byte por byte mediante SHA-256 con los de esta carpeta. Las copias de revisión contienen solo las imágenes; los PDF y medidas fuente permanecen aquí.

## Medidas del fixture

| Escenario | Disponible (pt) | Natural original (pt) | Natural en tres líneas (pt) | Tamaño conservado original → distribuido |
| --- | ---: | ---: | ---: | ---: |
| 1, una columna | 440,37656 | 320,80669 | 115,56438 | 100 % → 100 % |
| 2, dos columnas | 189,9923 | 320,80669 | 115,56438 | 59,22 % → 100 % |
| 3, ZIP de dos columnas | 183,94 | 320,80669 | 115,56438 | 57,34 % → 100 % |

Son medidas de estos documentos sintéticos. La escala expresa el tamaño conservado; el PDF completo conserva la autoridad sobre fuentes, geometría y composición. No se extrapolan las cifras a otras plantillas.

## Revisión y alcance

El revisor independiente emitió **`ship`**, sin correcciones materiales, a partir del código y las trece imágenes. Su revisión cubrió persistencia del sistema existente, fidelidad al contrato, techo de calidad, correcciones materiales y elementos a conservar (`persistence`, `fidelity`, `ceiling`, `material_fixes`, `keep`). Es una aprobación limitada de la ampliación nativa mostrada; no ejecutó la batería ni certificó recorridos físicos de teclado o VoiceOver.

La validación funcional registrada por separado pasó **119 Core + 64 App = 183 pruebas ejecutadas**. El informe App muestra 67 al incluir tres capturas optativas omitidas; no se contabilizan como ejecutadas. La captura N3 pasó por separado. Véanse `test-results-0.11.0.txt` en la raíz, los logs de `/tmp/naberius-width/` y [TESTING.md](../TESTING.md). La evidencia de código incluye conservación de identidad/contenido/referencias, deshacer/rehacer, reapertura y bloqueo de propuestas anteriores; las imágenes por sí solas no prueban esos comportamientos.

No se ejecutó detector web porque el artefacto es nativo. La automatización física CUA permanece bloqueada por la raíz de trabajo enlazada documentada en TESTING; no se alteró la seguridad del sistema. Las capturas y el veredicto tampoco certifican todos los requisitos P0, accesibilidad integral ni notarización. El cierre de instalación registrado por separado en TESTING confirma `/Applications/Naberius.app`, versión 0.11.0 build 16, firma ad hoc estricta y binario idéntico al paquete. La copia 0.10.0 anterior se movió a la Papelera. La entrega sigue siendo local.

La correspondencia visual se contrastó con `Brand.swift`, `EquationEditorView.swift`, `EquationPreviewSection.swift`, `EquationLineOptions.swift` y `QuickMathPreview.swift`, además de PRODUCT, DESIGN y BRAND. Se conserva el acento adaptativo, la tipografía semántica de sistema y las superficies nativas; no se añaden tokens globales. La base histórica 0.2.0/0.3.0 y el sello anterior del catálogo HTML se registran como deriva previa en la guía de N3, sin modificar DESIGN, BRAND ni `.impeccable/design.json`.
