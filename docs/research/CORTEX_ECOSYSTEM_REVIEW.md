# Cortex y sus referencias para Naberius

Revisión del 4 de noviembre de 2026. Base local: Naberius 0.7.0, commit `68941f9`. Se leyeron fuentes y metadatos mediante GitHub; no se instalaron ni ejecutaron estos proyectos, modelos o servicios. Es una evaluación de integración acotada, no una auditoría completa ni una medición de memoria.

## Decisión

La referencia técnica más útil es **LaTeX Workshop** para diagnósticos y recetas de compilación. **Cortex** aporta ideas de organización de herramientas académicas y galería de plantillas. **Serendipity** aporta referencias cromáticas. **Continue** queda como referencia de interacción para propuestas revisables: su README actual anuncia fin de mantenimiento y una versión final 2.0.0.

El criterio del usuario prevalece: procesamiento de documentos local, herramientas sencillas que permitan concentrarse en el contenido, y ninguna necesidad de IA para escribir, citar, revisar o componer. Una IA futura solo tendría sentido si es local, opcional, sencilla y con consumo medido aceptable en el equipo de referencia. Esta revisión no justifica añadir un modelo ni un agente a Naberius.

## Revisiones consultadas

| Proyecto | Revisión | Último commit de la rama consultada | Licencia observada |
| --- | --- | --- | --- |
| [Cortex](https://github.com/mtybadger/cortex/tree/3f4e8ff0c27a161d24beeddbaeb15cecd8b64aa0) | `3f4e8ff` | 9 de octubre de 2024 | MIT en la raíz; componentes con sus propias licencias |
| [LaTeX Workshop](https://github.com/James-Yu/LaTeX-Workshop/tree/2f5a60a11a99f33013c1235f0499546cc831cfcb) | `2f5a60a` | 3 de noviembre de 2026 | MIT |
| [Continue](https://github.com/continuedev/continue/tree/5522c6f44ca0ac3528b37244818fbfa39b5af470) | `5522c6f` | 21 de julio de 2026 | Apache-2.0 |
| [Serendipity para VS Code](https://github.com/Serendipity-Theme/vs-code/tree/b7b07d0347d14211f31a9289099275583d8673be) | `b7b07d0` | 25 de mayo de 2026 | MIT |

Las fechas describen esas ramas y no prueban por sí mismas el estado de otros sitios o distribuciones. La organización Serendipity agrupa varios ports; se examinó su repositorio para VS Code.

## Cortex: qué hace y qué conviene aprovechar

Cortex es un fork de VS Code para trabajo académico con IA. El árbol revisado contiene `cortex-cite`, `cortex-templates`, una copia de Continue y una copia de LaTeX Workshop. Su base declara Electron 30.1.2 y VS Code 1.95.1; las extensiones incorporadas declaran Continue 0.8.73 y LaTeX Workshop 10.4.1. Son versiones distintas de los proyectos originales consultados hoy. [README](https://github.com/mtybadger/cortex/blob/3f4e8ff0c27a161d24beeddbaeb15cecd8b64aa0/README.md), [manifiesto](https://github.com/mtybadger/cortex/blob/3f4e8ff0c27a161d24beeddbaeb15cecd8b64aa0/package.json).

Las ideas aprovechables son acercar bibliografía, plantillas y revisión al documento, y presentar plantillas mediante miniaturas. El selector ofrece siete entradas, entre ellas IEEE, ICML, NeurIPS y un informe de laboratorio. Descarga ZIPs conocidos, los extrae y abre una carpeta: no demuestra un importador que configure automáticamente cualquier revista. Naberius ya analiza los paquetes aportados por el usuario; una galería local sería una mejora de descubrimiento. [Selector](https://github.com/mtybadger/cortex/blob/3f4e8ff0c27a161d24beeddbaeb15cecd8b64aa0/extensions/cortex-templates/src/extension.ts), [catálogo](https://github.com/mtybadger/cortex/blob/3f4e8ff0c27a161d24beeddbaeb15cecd8b64aa0/extensions/cortex-templates/resources/latex-templates.json).

Hay límites concretos para reutilizar sus módulos:

- **Citas remotas y generativas.** Busca en Semantic Scholar y envía los datos del resultado a `gpt-4o` para obtener BibTeX. La consulta directa a Crossref aparece comentada. Esto no encaja con el funcionamiento local acordado. Conviene conservar los metadatos importados y el motor CSL determinista de Naberius. [Búsqueda](https://github.com/mtybadger/cortex/blob/3f4e8ff0c27a161d24beeddbaeb15cecd8b64aa0/extensions/cortex-cite/src/utils/queryUtils.ts), [generación](https://github.com/mtybadger/cortex/blob/3f4e8ff0c27a161d24beeddbaeb15cecd8b64aa0/extensions/cortex-cite/src/providers/PapersViewProvider.ts#L143).
- **Cambios bibliográficos antes de validar.** El código añade el BibTeX al archivo antes de extraer la clave. La expresión usada admite `\w+`; una clave válida con guion puede provocar un error después de haber modificado el archivo. Es una conclusión de lectura, no una prueba ejecutada. [Orden de operaciones](https://github.com/mtybadger/cortex/blob/3f4e8ff0c27a161d24beeddbaeb15cecd8b64aa0/extensions/cortex-cite/src/providers/PapersViewProvider.ts#L184).
- **Telemetría y red al activar plantillas.** El módulo identifica `machineId` mediante PostHog, registra eventos de creación y descarga catálogo/imágenes al activarse. Para Naberius interesa el catálogo y su presentación local, con recursos preparados y sin esos envíos. [Activación](https://github.com/mtybadger/cortex/blob/3f4e8ff0c27a161d24beeddbaeb15cecd8b64aa0/extensions/cortex-templates/src/extension.ts#L22).
- **Cobertura limitada en los módulos propios.** Los dos archivos de prueba examinados contienen únicamente el ejemplo generado por la plantilla de extensión. No acreditan importación, búsquedas, citas o integridad de archivos. [Prueba de citas](https://github.com/mtybadger/cortex/blob/3f4e8ff0c27a161d24beeddbaeb15cecd8b64aa0/extensions/cortex-cite/src/test/extension.test.ts), [prueba de plantillas](https://github.com/mtybadger/cortex/blob/3f4e8ff0c27a161d24beeddbaeb15cecd8b64aa0/extensions/cortex-templates/src/test/extension.test.ts).

## LaTeX Workshop: la referencia funcional principal

La revisión declara 10.20.0 y requiere VS Code 1.114.0 o posterior. Es una extensión TypeScript que necesita un motor TeX; no es un motor completo incorporable directamente a SwiftUI.

Aporta patrones útiles de recetas, ejecución por pasos, cancelación, coordinación de peticiones, análisis de errores y avisos, estructura del documento y SyncTeX. Para Naberius conviene adaptar porciones acotadas a Swift, conservando UUID, PDFKit y el aislamiento del compilador. Las recetas deben resolver herramientas locales conocidas; los comandos arbitrarios o comentarios ejecutables del proyecto no deben convertirse automáticamente en acciones de Naberius. [Sistema de compilación](https://github.com/James-Yu/LaTeX-Workshop/blob/2f5a60a11a99f33013c1235f0499546cc831cfcb/src/compile/README.md), [recetas](https://github.com/James-Yu/LaTeX-Workshop/blob/2f5a60a11a99f33013c1235f0499546cc831cfcb/src/compile/recipe.ts).

La oportunidad más directa es transformar el registro en avisos comprensibles: referencia ausente, carácter sin glifo, recurso faltante o contenido que desborda. El mapa de archivos por bloque de Naberius permite asociar los diagnósticos a UUID cuando el registro identifica una fuente generada. Si falla la composición, esa asociación debe resolverse antes de eliminar el trabajo temporal. [Parser de registros](https://github.com/James-Yu/LaTeX-Workshop/blob/2f5a60a11a99f33013c1235f0499546cc831cfcb/src/parse/parser/latexlog.ts).

Su panel matemático renderiza la fórmula del documento a una imagen. **No proporciona el editor visual estructurado de matrices y expresiones anidadas pendiente en Naberius.** Esa mejora requiere un modelo matemático versionado y controles nativos. [Panel](https://github.com/James-Yu/LaTeX-Workshop/blob/2f5a60a11a99f33013c1235f0499546cc831cfcb/src/preview/math-preview-panel.ts), [visor de imagen](https://github.com/James-Yu/LaTeX-Workshop/blob/2f5a60a11a99f33013c1235f0499546cc831cfcb/resources/mathpreviewpanel/mathpreview.js).

## Continue y Serendipity

El [README actual de Continue](https://github.com/continuedev/continue/blob/5522c6f44ca0ac3528b37244818fbfa39b5af470/README.md#L19) declara que el repositorio ya no recibe mantenimiento activo y anuncia una entrega final 2.0.0, retirando autenticación y telemetría anónima. Ese estado no debe confundirse con la copia 0.8.73 de Cortex. Su enfoque de revisar propuestas antes de aceptarlas es una referencia útil de interacción. Incorporar todo el agente y su infraestructura requeriría una justificación que hoy no existe para Naberius. No se evaluó rendimiento de modelos locales.

[Serendipity](https://github.com/Serendipity-Theme/vs-code/blob/b7b07d0347d14211f31a9289099275583d8673be/README.md) es un conjunto de temas: Morning, Midnight, Sunset y Electric. Se leyeron las paletas de los tres primeros. Puede orientar contraste, selección y tono de superficies; el uso propuesto conserva la identidad de METATRON y los controles semánticos de macOS. No es una biblioteca de edición ni de composición. Su tipografía de ejemplo para código no sustituye la tipografía académica del documento.

## Lotes propuestos con funcionamiento local

| Prioridad | Mejora | Base y alcance |
| --- | --- | --- |
| 1 | Ecuaciones anidadas y matrices | Mantener el siguiente lote acordado: modelo Swift versionado, controles visuales y Tectonic existente para la prueba. Sin IA. |
| 2 | Revisión del documento | Detectar referencias cruzadas ausentes, bibliografía incompleta/duplicada y problemas de composición; acciones para localizar el bloque y corregir. Adaptar patrones de LaTeX Workshop. |
| 3 | Plantillas locales más claras | Miniaturas, requisitos del paquete y diagnóstico visibles antes de aplicar; reutilizar el importador actual. |
| 4 | Recetas editoriales adicionales | Detectar motores locales y, después, incorporar pasos acotados de LuaLaTeX/Biber con cancelación y pruebas. No equivale a instalar LaTeX Workshop. |
| 5 | Terminación visual | Tomar referencias de Serendipity para detalles de lectura, selección y superficies, manteniendo la familia visual. |

Los costos son decisiones de implementación pendientes: no se ha medido RAM, CPU ni latencia de estas aplicaciones. Una IA local no se presupone ligera por funcionar sin nube. Las mejoras iniciales no la necesitan.

Licencias comprobadas: [Cortex](https://github.com/mtybadger/cortex/blob/3f4e8ff0c27a161d24beeddbaeb15cecd8b64aa0/LICENSE.txt), [LaTeX Workshop](https://github.com/James-Yu/LaTeX-Workshop/blob/2f5a60a11a99f33013c1235f0499546cc831cfcb/LICENSE.txt), [Continue](https://github.com/continuedev/continue/blob/5522c6f44ca0ac3528b37244818fbfa39b5af470/LICENSE), [Serendipity](https://github.com/Serendipity-Theme/vs-code/blob/b7b07d0347d14211f31a9289099275583d8673be/LICENSE). Cualquier código adaptado debe conservar los avisos de su componente; las plantillas y recursos tienen sus propias condiciones.

Esta revisión deja un documento local. No incorpora dependencias, cambios de aplicación ni publicaciones en GitHub.
