# Mejoras posibles desde SwiftMath, Texpile, Lattice, Typetex y Modern-LaTeX-Editor

Revisión: 29 de noviembre de 2026, America/Santiago. Base: Naberius 0.9.1 local. El objetivo de esta entrega es una lista priorizada de mejoras implementables. No se modificó la aplicación ni se incorporó una dependencia durante la revisión.

Se siguió craft-anything v2 por la ruta de código fuente disponible: inventario, lectura focalizada, comparación con Naberius y propuestas con aceptación. No se ejecutaron los proyectos originales ni se inició un constructor externo. Las capacidades descritas proceden de código y documentación, no de una certificación de uso. `LATEX_EDITORS_EVIDENCE.json` conserva commits, fuentes, hashes y límites; el conector no devolvió Evidence IDs de Craft Anything.

## Referencias examinadas

| Repositorio | Revisión | Qué aporta a este encargo | Licencia principal observada |
| --- | --- | --- | --- |
| [SwiftMath](https://github.com/mgriebling/SwiftMath/tree/dc079d84dfdc2f782a124c1506d025ed15967f4e) | `dc079d8` | Renderizador matemático nativo, errores de análisis y control de ancho. | MIT; las fuentes incluidas tienen sus propios avisos. |
| [Texpile](https://github.com/texpile/texpile/tree/ec6b3148ecb5ead928c6ea36a3410fa8a22eda86) | `ec6b314` | Fragmentos, historial local, validación de cachés y flujo de edición visual. | AGPL-3.0. |
| [Lattice](https://github.com/lattice-writer/lattice/tree/36d97e24a412e72fa7df73b2ec45229f137cfb12) | `36d97e2` | Preparación del entorno TeX, notas, PDF de revisión, historial y paquetes de entrega. | Apache-2.0 en la raíz; no implica una licencia única para todos los componentes. |
| [Typetex](https://github.com/jonasgunklach/Typetex/tree/18342eb0b7011b0727c54b0c8730ba4851b2e593) | `18342eb` | Organización nativa de fragmentos y banco visual de un documento de prueba. | No se encontró LICENSE/COPYING/NOTICE en las 133 entradas del árbol revisado. La reutilización de código queda pendiente de aclaración. |
| [Modern-LaTeX-Editor](https://github.com/InMDev/Modern-LaTeX-Editor/tree/ae599030bf6bbc9fe9ade83921452ee61e9f7750) | `ae59903` | Agrupación de símbolos y estructuras matemáticas. | AGPL-3.0. |

El inventario recursivo de Texpile devolvió un cierre de transporte, también en el subárbol grande del editor. Se revisaron la raíz, directorios concretos, las 224 entradas del subárbol Electron y los archivos enlazados abajo. No se convierte esa cobertura parcial en una afirmación de ausencia global. Los otros cuatro inventarios devolvieron `truncated: false`. Las fechas de commits del JSON están en UTC; un commit UTC del 30 de noviembre puede corresponder al 29 en Santiago.

## Lo que Naberius ya resuelve

Ya existen ecuaciones estructuradas anidadas, matrices y líneas alineadas; selección de partes; un menú de símbolos; composición matemática individual con Tectonic; páginas de dos columnas; tres vistas; SyncTeX; importación de ZIP/BibTeX; recuperación, deshacer y exportación de un proyecto LaTeX. Esas funciones no se cuentan como novedades por volver a encontrarlas en otra app.

La vista de estructura de la ecuación usa componentes SwiftUI y una familia serif de sistema. La prueba matemática requiere «Componer con LaTeX». La caché ya existe y se vacía al llegar a 32 expresiones: no es correcto proponer una caché como si no hubiera ninguna. La oportunidad es hacer más inmediata y legible la vista matemática y ajustar su retención si pasa a actualizarse continuamente.

## Propuestas

Los esfuerzos son estimaciones técnicas de alcance, no presupuestos ni plazos medidos. Actualización del 30 de noviembre: N1 y N2 tienen una primera implementación local en 0.10.0, descrita en [MATH_TOOLS.md](../MATH_TOOLS.md). N3 se incorpora en 0.11.0; su alcance y pruebas están en [EQUATION_WIDTH.md](../EQUATION_WIDTH.md). N4 y N5 se incorporan en 0.12.0 local; ver [motor y catálogo](../RUNTIME_AND_TEMPLATES.md). Los demás puntos siguen pendientes. Los criterios siguientes se conservan como referencia del estudio.

### N1. Vista matemática nativa durante la edición

**Prioridad alta. Esfuerzo medio, con prueba de viabilidad previa.**

Usar SwiftMath para una vista rápida que se actualice al modificar una parte de la fórmula, conservando el editor estructurado actual. El PDF completo y la prueba tipográfica definitiva siguen usando Tectonic y la clase editorial real. No se promete que una vista rápida reproduzca todas las fuentes/macros de cualquier revista.

Fuentes: [MTMathUILabel](https://github.com/mgriebling/SwiftMath/blob/dc079d84dfdc2f782a124c1506d025ed15967f4e/Sources/SwiftMath/MathRender/MTMathUILabel.swift), [MathImage](https://github.com/mgriebling/SwiftMath/blob/dc079d84dfdc2f782a124c1506d025ed15967f4e/Sources/SwiftMath/MathBundle/MathImage.swift), [Package.swift](https://github.com/mgriebling/SwiftMath/blob/dc079d84dfdc2f782a124c1506d025ed15967f4e/Package.swift).

**Aceptación:** fracciones anidadas, raíces, matrices, límites y texto; claro/oscuro; actualización fuera del trabajo pesado del editor; medición de memoria y respuesta en el Mac de referencia. Una expresión no soportada mantiene el modelo y ofrece la prueba LaTeX. La documentación reconoce funciones ausentes como `\middle`, y SwiftMath no es por sí mismo un editor interactivo ni un motor TeX completo. La caché nueva debe contemplar fuente, tamaño y ancho sin borrar innecesariamente todas las expresiones visibles.

### N2. Símbolos y fragmentos buscables

**Prioridad alta. Esfuerzo bajo a medio.**

Ampliar el menú fijo a búsqueda por nombre en español, categorías, favoritos y recientes. Añadir recetas estructuradas reutilizables: expresión por casos, matriz identidad, fracción con raíz y operadores con límites. Insertarlas en la parte activa manteniendo deshacer. Primero catálogo integrado y preferencias personales; los fragmentos portables por documento pueden evaluarse después.

Fuentes: [fragmentos de Texpile](https://github.com/texpile/texpile/blob/ec6b3148ecb5ead928c6ea36a3410fa8a22eda86/docs/snippets.md), [búsqueda nativa en Typetex](https://github.com/jonasgunklach/Typetex/blob/18342eb0b7011b0727c54b0c8730ba4851b2e593/Typetex/Views/Snippets/SnippetsView.swift), [grupos de símbolos en Modern-LaTeX-Editor](https://github.com/InMDev/Modern-LaTeX-Editor/blob/ae599030bf6bbc9fe9ade83921452ee61e9f7750/src/features/Math/MathToolbar.jsx).

**Aceptación:** encontrar un símbolo por su nombre, insertar una receta sin perder la selección y deshacerla como una operación. Las recetas se expresan mediante MathTerm, sin ejecutar código de fragmentos externos. De Typetex se adopta la idea de interacción, no su código mientras la licencia esté sin aclarar.

### N3. Ayuda para fórmulas demasiado anchas

**Prioridad alta por los problemas previos de columnas. Esfuerzo medio.**

Mostrar la fórmula con el ancho disponible de su columna, advertir antes de reducirla demasiado y ofrecer una distribución en líneas reutilizando el modo alineado existente. No es añadir otra vez dos columnas ni alineación: es ayudar al usuario a elegir una representación legible. Un cambio estructural se acepta expresamente y puede deshacerse.

Fuente: [control de ancho de SwiftMath](https://github.com/mgriebling/SwiftMath/blob/dc079d84dfdc2f782a124c1506d025ed15967f4e/Sources/SwiftMath/MathRender/MTMathUILabel.swift#L190). Su código aclara que `preferredMaxLayoutWidth` es una sugerencia, no una garantía de límite duro.

**Aceptación:** pruebas con una y dos columnas, números de ecuación, matrices altas y cambios de tamaño. El PDF debe verificar la decisión; ninguna sugerencia puede cambiar silenciosamente el significado de la expresión.

### N4. Preparación autónoma del motor y sus recursos

**Prioridad alta para 1.0. Esfuerzo alto.**

Completar la instalación en un Mac sin Codex: localizar o proporcionar un Tectonic adecuado, comprobar arquitectura/versión/integridad y guiar la preparación de paquetes. Mantener explícitas las descargas y volver a verificar sin red. La acción actual prepara recursos cuando hay motor; la autonomía del motor se incorpora localmente en 0.12.0; la distribución en otro Mac mantiene verificaciones pendientes.

Fuentes: [preparación TeX de Lattice](https://github.com/lattice-writer/lattice/blob/36d97e24a412e72fa7df73b2ec45229f137cfb12/src-tauri/lattice-core/src/tex_setup.rs) y [descargas fijadas por versión y hash](https://github.com/lattice-writer/lattice/blob/36d97e24a412e72fa7df73b2ec45229f137cfb12/src-tauri/lattice-core/src/tex_setup/installer.rs). Typetex también documenta una integración nativa con Tectonic, pero el inventario examinado del XCFramework contiene encabezados y metadatos, no la biblioteca estática necesaria para reproducir esa distribución.

**Aceptación:** instalación limpia, documento real, preparación explícita y PDF posterior sin conexión. Reutilizar el patrón de comprobación, no copiar el instalador BasicTeX de Lattice ni instalar su ecosistema completo.

### N5. Catálogo de plantillas con pruebas y estados claros

**Prioridad alta para 1.0. Esfuerzo medio.**

Distinguir PDF de referencia incluido, prueba generada localmente y miniatura genérica. Mostrar entrada principal, motor y recursos faltantes. Una prueba propia reutilizable permite comprobar el efecto de una plantilla sin aplicarla a ciegas al documento.

Fuentes: [caché validada de recursos de Texpile](https://github.com/texpile/texpile/blob/ec6b3148ecb5ead928c6ea36a3410fa8a22eda86/electron/src/packages/probeCache.ts) y [banco de prueba de Typetex](https://github.com/jonasgunklach/Typetex/blob/18342eb0b7011b0727c54b0c8730ba4851b2e593/Typetex/Views/PDF/CHITestBenchView.swift). El segundo contiene un documento de ejemplo fijo; sus cifras ilustrativas no se toman como mediciones.

**Aceptación:** revalidar Springer, IEEE, CJS, JIMIS y MECS. Invalidar la prueba al cambiar paquete, recursos o motor. Las referencias con contenido distinto no se comparan píxel por píxel como si fueran el mismo documento. Esta propuesta concreta el lote 5 ya previsto.

### N6. Historial local con puntos de control nombrados

**Prioridad media, posterior al cierre de 1.0. Esfuerzo medio a alto.**

Añadir versiones que el usuario pueda nombrar, comparar y abrir como copia, por ejemplo antes de cambiar plantilla o reorganizar un artículo. Complementa el diario de recuperación y deshacer actuales. Aplicar límites de espacio y retención; no guardar una copia completa por cada tecla.

Fuentes: [historial local de Texpile](https://github.com/texpile/texpile/blob/ec6b3148ecb5ead928c6ea36a3410fa8a22eda86/electron/src/localHistory.ts) y [restauración como nueva transacción en Lattice](https://github.com/lattice-writer/lattice/blob/36d97e24a412e72fa7df73b2ec45229f137cfb12/docs/project-history-architecture.md).

**Aceptación:** recuperación tras cierre, movimiento del archivo, imágenes/referencias conservadas y restauración sin sobrescribir trabajo nuevo. No hace falta introducir Git, sincronización o agentes para ofrecerlo.

### N7. Notas de revisión locales y PDF con comentarios

**Prioridad media, posterior. Esfuerzo alto.**

Permitir notas manuales asociadas a párrafos/objetos y pendientes resueltos. Después exportar las notas elegidas como comentarios estándar en una copia del PDF, usando PDFKit. La relación con el documento editable se conserva por UUID y la del PDF por su versión/identidad, evitando mover una nota silenciosamente al regenerar páginas.

Fuentes: [anotaciones locales de Lattice](https://github.com/lattice-writer/lattice/blob/36d97e24a412e72fa7df73b2ec45229f137cfb12/src-tauri/lattice-core/src/project/annotations.rs) y [PDF de revisión](https://github.com/lattice-writer/lattice/blob/36d97e24a412e72fa7df73b2ec45229f137cfb12/src-tauri/lattice-core/src/review_pdf.rs).

**Aceptación:** guardar/reabrir notas, exportar una copia y leer los comentarios en Vista Previa; tratar expresamente un PDF anterior. Se requiere diseñar persistencia/migración. Las propuestas y respuestas de agentes de Lattice quedan fuera: el beneficio manual funciona sin IA ni nube.

### N8. ZIP de entrega editorial verificable

**Prioridad media. Esfuerzo medio.**

Convertir la exportación de carpeta actual en un paquete con entrada identificada, recursos y avisos/licencias requeridos, más un informe de archivos faltantes. Mostrar qué se incluye antes de generar el ZIP y verificar que una copia trasladada componga con el motor declarado.

Fuente: [paquete de entrega de Lattice](https://github.com/lattice-writer/lattice/blob/36d97e24a412e72fa7df73b2ec45229f137cfb12/src-tauri/lattice-core/src/latex/arxiv.rs).

**Aceptación:** prueba en carpeta nueva, sin rutas absolutas ni dependencias accidentales del Mac original. Los originales siguen conservados en `.nab`. El modelo sirve de inspiración; no se promete compatibilidad con arXiv o cualquier revista por comprimir el proyecto.

### N9. Ficha rápida de una cita dentro del editor

**Prioridad media. Esfuerzo bajo a medio en el editor; mayor si se amplía al PDF.**

Mostrar autor, título, año y localizador al seleccionar una cita, con acceso directo al registro. Reutilizar los datos del documento y ofrecer teclado/clic, no solo hover. La búsqueda e importación existentes no se vuelven a implementar.

Fuente: [identificación y ficha de citas de Lattice](https://github.com/lattice-writer/lattice/blob/36d97e24a412e72fa7df73b2ec45229f137cfb12/src/pdf/pdf-citation-hover.tsx).

**Aceptación:** una cita múltiple muestra sus fuentes correctas. En el PDF solo se habilita si hay un vínculo identificable y comprobado; el número visible no se usa para adivinar un registro.

## Orden recomendado

1. Prototipo aislado de N1 con las ecuaciones actuales. Evaluar cobertura, fuente, memoria, fluidez y convivencia con Swift 6 antes de incorporar la dependencia.
2. N2 para mejorar la escritura cotidiana. Acotar N3 a asistencia legible, aprovechando el modo alineado ya existente.
3. N5 y N4 para cerrar la claridad de plantillas y la instalación independiente necesarias para la candidata 1.0.
4. N9 y N8 como utilidades complementarias; N6 y N7 en un ciclo posterior por su coste de persistencia e interfaz.

El lote 4 pendiente —conteo de selección y escritura estable— conserva su lugar en el plan. Estas referencias no justifican sustituir la pila nativa, abrir un servidor, introducir un agente o prometer compatibilidad total con LaTeX. Las implementaciones de motor persistente y las cifras de latencia de Texpile no se adoptan sin medir su coste en Naberius.

## Límites del análisis

No se compilaron SwiftMath ni los otros proyectos en el Mac de referencia. Las estimaciones de esfuerzo y las adaptaciones propuestas son inferencias técnicas. Modern-LaTeX-Editor presenta rutas de compilación local, remota, WASM experimental y, en ciertos despliegues, impresión del navegador: no son evidencia de un PDF TeX idéntico ni de funcionamiento íntegramente sin red. Su código incluye carga de KaTeX desde CDN y un servicio HTTP local; se toman ideas de organización, no esa arquitectura.

SwiftMath debe probarse con el subconjunto que genera MathTerm y mantener una salida explícita para lo no soportado. Typetex requiere aclarar permisos de reutilización y cómo se construye su motor distribuido antes de considerar código o binarios. La lista de ausencias de licencia se limita al árbol revisado; no descarta permisos publicados fuera de él.
