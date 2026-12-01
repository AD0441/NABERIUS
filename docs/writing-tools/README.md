# Evidencia de escritura e intercambio — 0.13.0

Registro local del 1 de diciembre de 2026. La [guía de escritura, revisión e intercambio](../WRITING_AND_EXCHANGE.md) describe el uso y sus límites; [STATUS](../STATUS.md) y [TESTING](../TESTING.md) mantienen el estado general. Esta ampliación conserva las superficies nativas existentes de Naberius.

## Procedencia de las 16 capturas

[WritingToolsAppTests.swift](../../Tests/NaberiusAppTests/WritingToolsAppTests.swift), suite `WritingToolsEvidenceTests`, aloja las vistas SwiftUI reales en `NSHostingView` dentro de ventanas de desarrollo y las rasteriza mediante `cacheDisplay`. La prueba `capture` genera 14 imágenes; `damagedHistory` añade otras dos después de dañar intencionalmente una versión y conservar otra válida. Son documentos y estados sintéticos. Las exportaciones preparadas se construyen con `EditorialExport.prepare` y `MarkdownExport`, sin simular sus inventarios mediante texto decorativo.

La activación es optativa mediante `NABERIUS_WRITING_CAPTURE_DIR`. Esta ejecución produjo los originales en `/tmp/naberius-0130/release-evidence`; el registro completo es `/tmp/naberius-0130/release-tests.log`. Las 16 imágenes se copiaron a esta carpeta y a `.impeccable/review/writing-tools`. Se comprobó igualdad de bytes entre las tres ubicaciones. Las rutas de `/tmp` pertenecen a la sesión y pueden desaparecer; las copias del repositorio conservan la evidencia.

| Archivos | Estado mostrado | Vista (pt) | PNG (píxeles) |
| --- | --- | --- | --- |
| [history-light.png](history-light.png), [history-dark.png](history-dark.png) | Historial con una versión guardada | 700 × 510 | 1400 × 1020 |
| [history-damaged-light.png](history-damaged-light.png), [history-damaged-dark.png](history-damaged-dark.png) | Versión sana disponible junto al aviso y eliminación de una dañada | 700 × 510 | 1400 × 1020 |
| [notes-light.png](notes-light.png), [notes-dark.png](notes-dark.png) | Notas pendiente y resuelta, ancladas al documento | 700 × 510 | 1400 × 1020 |
| [markdown-ready-light.png](markdown-ready-light.png), [markdown-ready-dark.png](markdown-ready-dark.png) | Markdown preparado, advertencias y vista desplegable del texto | 700 × 510 | 1400 × 1020 |
| [editorial-ready-light.png](editorial-ready-light.png), [editorial-ready-dark.png](editorial-ready-dark.png) | ZIP preparado, entrada, inventario y licencias identificadas | 700 × 510 | 1400 × 1020 |
| [editorial-empty.png](editorial-empty.png) | ZIP antes de preparar, Aqua | 700 × 510 | 1400 × 1020 |
| [citation-light.png](citation-light.png), [citation-dark.png](citation-dark.png) | Registro local de una cita y su localizador | 390 × 370 | 780 × 740 |
| [counts-light.png](counts-light.png), [counts-dark.png](counts-dark.png) | Conteos del cuerpo y selección sintética | 340 × 400 | 680 × 800 |
| [workspace.png](workspace.png) | Espacio de trabajo con documento de ejemplo, Aqua | 1160 × 770 | 2320 × 1540 |

Los pares `light`/`dark` aplican Aqua/Dark Aqua explícitamente. Los PNG tienen una escala de dos píxeles por punto en esta sesión. Son medidas de los fixtures, no tokens nuevos ni tamaños obligatorios para todas las ventanas.

## Sistema conservado

[WritingToolsViews.swift](../../Sources/Naberius/WritingToolsViews.swift) añade hojas para historial, notas y exportaciones, y popovers para conteos y ficha de cita. Usa controles SwiftUI/AppKit, estilos de texto de sistema, `windowBackgroundColor`, `separatorColor` y estados semánticos. No añade una paleta, tipografía o animación global. El documento conserva Latin Modern y el sistema semántico existente. La marca, **Creado por Sebastián Pastén F.** y [Ko-fi de la familia](https://ko-fi.com/C0C51WQ1T0) mantienen sus fuentes en `Brand`.

[DESIGN.md](../../DESIGN.md), [BRAND.md](../BRAND.md) y `.impeccable/design.json` son registros históricos de 0.2.0/0.3.0 y sus ampliaciones documentadas. Su desfase de versión respecto de 0.13.0 no acredita un cambio de sistema: esta entrega conserva sus decisiones aplicables. El sello anterior del catálogo HTML es una deriva previa ya registrada; no se toma como implementación nativa ni se modifica en esta ampliación.

## Validación funcional y límites

La ejecución completa informó 136 pruebas Core, con una omitida de caché vacía, y 78 App, con cuatro capturas ajenas a este alcance omitidas: **209 pruebas ejecutadas y aprobadas**, de las cuales 206 son funcionales, una revalida el catálogo y dos generan estas capturas. Los totales informados incluyen las cinco omitidas; no se contabilizan como ejecutadas. El resultado del paquete optimizado y de la instalación se registra por separado en [TESTING](../TESTING.md).

Las pruebas de [WritingToolsTests.swift](../../Tests/NaberiusCoreTests/WritingToolsTests.swift) y [WritingToolsAppTests.swift](../../Tests/NaberiusAppTests/WritingToolsAppTests.swift) cubren persistencia y recuperación, copia de historial con destinos semánticos, retención y corrupción, notas con deshacer, exportaciones y conteos. La copia PDF comprueba que las anotaciones estándar conservan el original. La ubicación de notas exige el PDF vigente y su mapa SyncTeX; los objetos se localizan en el párrafo contenedor, como explica la guía. Las capturas por sí solas no prueban esos comportamientos.

No son fotografías de pantalla ni una sesión física de clics. No acreditan teclado, VoiceOver, foco de una ventana instalada, flujo completo de diálogos de guardado o accesibilidad integral. La interacción física CUA permaneció bloqueada por el error de raíz de trabajo enlazada del entorno; no por una pantalla bloqueada. No se ejecutó detector HTML/CSS porque el artefacto es nativo. Esta evidencia no certifica todos los requisitos P0, notarización ni instalación en otro Mac.
