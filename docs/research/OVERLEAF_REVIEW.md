# Overleaf como referencia para Naberius

Revisión del 29 de noviembre de 2026. Se aplicó la ruta de código fuente de la skill craft-anything: inspección directa, implementación propia y comprobación de entradas/salidas. No se inició un constructor externo ni se ejecutó Overleaf.

Objetivo: mejorar la composición y la recuperación de errores sin cambiar SwiftUI/AppKit, el archivo portable, el motor Tectonic ni el trabajo local. Base de Naberius: `7af22d044e1b3a177b3e5680e2b0fe09f39f09a1`, versión 0.9.0.

## Identidad y evidencia

Repositorio [overleaf/overleaf](https://github.com/overleaf/overleaf), commit `e039ad26c5bf5422eb57b89fc7e57c75055e631d` (17 de septiembre de 2026). La fecha de revisión no es la fecha del commit. `OVERLEAF_EVIDENCE.json` registra rutas, hashes de blobs y límites. El conector GitHub no devolvió Evidence IDs del tipo Craft Anything; no se inventaron.

Se leyó código TypeScript/JavaScript y documentación del repositorio. Esto demuestra decisiones de implementación de esa revisión, no una sesión ejecutada del servicio alojado. La licencia declarada de Overleaf es AGPL-3.0. Naberius conserva su licencia y sus avisos; esta entrega implementa las reglas en Swift sin incluir archivos fuente ni recursos de Overleaf.

## Hallazgos y decisiones

| Pregunta | Evidencia estática de Overleaf | Decisión para Naberius | Estado |
| --- | --- | --- | --- |
| ¿Cómo conserva el contexto del error? | [Lector de registros, líneas 79–131](https://github.com/overleaf/overleaf/blob/e039ad26c5bf5422eb57b89fc7e57c75055e631d/services/web/frontend/js/ide/log-parser/latex-log-parser.ts#L79): lectura de errores y contexto asociado. | Agrupar mensaje, línea TeX y continuación en una sola incidencia acotada. | Implementado y probado. |
| ¿Cómo distingue avisos de paquetes y composición? | [Avisos, líneas 203–273](https://github.com/overleaf/overleaf/blob/e039ad26c5bf5422eb57b89fc7e57c75055e631d/services/web/frontend/js/ide/log-parser/latex-log-parser.ts#L203): tratamiento de mensajes simples, multilínea y cajas. | Reconocer avisos de paquetes/clases, fuentes y cajas Underfull. Mantener errores fatales como errores aunque su texto mencione citas o referencias. | Implementado y probado. |
| ¿Cómo presenta un tiempo agotado? | [Panel de errores, líneas 83–96](https://github.com/overleaf/overleaf/blob/e039ad26c5bf5422eb57b89fc7e57c75055e631d/services/web/frontend/js/features/pdf-preview/components/error-logs.tsx#L83) y [estado de composición](https://github.com/overleaf/overleaf/blob/e039ad26c5bf5422eb57b89fc7e57c75055e631d/services/web/frontend/js/shared/context/local-compile-context.tsx) distinguen ese estado de otros fallos. | Razón de fallo propia para tiempo agotado, reloj monótono, registro parcial conservado y aviso legible. Cancelar sigue siendo una cancelación explícita. | Implementado y probado. |
| ¿Cómo evita ruido de múltiples pasadas? | [Tratamiento de salidas, líneas 130–142](https://github.com/overleaf/overleaf/blob/e039ad26c5bf5422eb57b89fc7e57c75055e631d/services/web/frontend/js/features/pdf-preview/util/output-files.ts#L130). | Eliminar repeticiones del mismo mensaje y ubicación; conservar errores iguales de archivos diferentes. La supresión de avisos transitorios requiere un análisis adicional de la pasada final. | Deduplicación implementada; filtrado por pasada pendiente. |
| ¿Podemos usar su navegación por pila de archivos? | [Pila de archivos](https://github.com/overleaf/overleaf/blob/e039ad26c5bf5422eb57b89fc7e57c75055e631d/services/web/frontend/js/ide/log-parser/latex-log-parser.ts#L276). | Conservar el criterio más restrictivo de Naberius: solo una ubicación explícita que coincida con su mapa generado permite saltar al editor. Las rutas entre comillas y con espacios se reconocen sin ampliar permisos. | Decisión aplicada y probada. |
| ¿Qué aporta al próximo lote de escritura? | [Segmentación Unicode](https://github.com/overleaf/overleaf/blob/e039ad26c5bf5422eb57b89fc7e57c75055e631d/services/web/frontend/js/features/word-count-modal/utils/segmenters.ts) y [conteo estructurado](https://github.com/overleaf/overleaf/blob/e039ad26c5bf5422eb57b89fc7e57c75055e631d/services/web/frontend/js/features/word-count-modal/utils/count-words-in-file.ts). | Referencia para palabras y caracteres de selección/documento mediante APIs nativas, sin llevar el analizador JavaScript al editor. | Candidato para lote 4; no implementado en esta entrega. |
| ¿Qué aporta a las plantillas? | [Selección del documento principal](https://github.com/overleaf/overleaf/blob/e039ad26c5bf5422eb57b89fc7e57c75055e631d/services/web/frontend/js/features/ide-settings/components/compiler-settings/root-document-setting.tsx). | Hacer visible la entrada efectiva y su compatibilidad en el catálogo existente. | Candidato para lote 5; no implementado en esta entrega. |

## Comparación con 0.9.0

La lectura del analizador anterior permite derivar sus límites: no reconocía varios avisos de paquetes, fuentes y cajas Underfull; trataba cada línea por separado y podía interpretar palabras de una frase corriente como un diagnóstico. Tampoco distinguía un tiempo agotado de una cancelación. Estas observaciones proceden del código anterior, no de una ejecución de Overleaf.

La implementación nueva se comprueba con entradas propias: avisos multilínea, errores fatales con nombres que contienen «reference», archivos editoriales distintos con el mismo error, rutas entre comillas, ecos del registro y texto normal. Los procesos sintéticos de prueba son nuestros fixtures locales; no son binarios ni scripts de un ZIP editorial. La composición real existente comprueba además un desborde y un error con UUID de párrafo.

Un fallo que solo traiga avisos en el registro añade también una incidencia de error. Un tiempo agotado no ofrece preparar paquetes como si ese fuera su diagnóstico. Los límites de tiempo de producción siguen siendo 90 segundos sin red y 900 durante preparación explícita; no se añadieron descargas automáticas.

## Alcance y preguntas abiertas

El nombre `local-compile-context` de Overleaf describe estado del cliente; no prueba composición íntegramente local ni justifica incorporar servicios. Esta entrega no añade Docker, cuentas, telemetría, IA ni procesos residentes. El aislamiento de paquetes y las opciones no confiables de Tectonic se mantienen.

No se comparó la apariencia con una sesión ejecutada de Overleaf. No se trasladaron colaboración, historial compartido, asistentes ni motores adicionales. La instalación independiente de otro Mac y la compatibilidad ampliada de plantillas siguen pendientes. La evidencia de pruebas de Naberius se registra en TESTING.md.
