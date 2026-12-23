# Estado de requisitos — 0.13.1

Esta matriz usa «implementado» para la capacidad presente y «parcial / pendiente» cuando no cubre todavía el alcance completo. TESTING.md contiene la evidencia ejecutada; implementado no significa auditado en todas sus variantes. P1/P2 se conservan como hoja de ruta, salvo funciones básicas que se hayan incorporado. La revisión 0.2.0 y su evidencia están en TYPESETTING.md; las capturas/ensayos acotados no sustituyen la auditoría completa con VoiceOver.

Corrección local 0.7.1: acceso directo a Resumen / Abstract desde Documento y la barra principal, edición amplia y variantes por idioma detectadas. Propiedades muestra el documento aunque hubiese un objeto seleccionado. Las macros de resumen se exportan en un párrafo sin perder los saltos almacenados en `.nab`. Se comprobaron guardado/reapertura y PDF MECS; evidencia en TESTING. Los lotes 1 y 2 del [plan de mejoras](IMPROVEMENT_PLAN.md) añaden edición de ecuaciones y tablas en contexto. El PDF ajusta las fórmulas anchas a su columna y conserva la numeración. Desde 0.8.1 la página editable sigue las dos columnas de la plantilla en Escritura y Editor + PDF.

La entrega local 0.8.2 añade ajuste de páginas al borrar contenido, restauración de selección y pruebas de deshacer/reapertura entre columnas. La preparación de LaTeX se ofrece desde sus errores y Configuración, prueba las fórmulas habituales de la plantilla y verifica el PDF sin conexión. La detección reconoce el Tectonic del runtime actual de Codex. El gesto físico de arrastre y la inspección visual final siguen pendientes por el bloqueo de CUA descrito en TESTING.

La entrega local 0.9.0 incorpora «Revisar documento»: comprobaciones locales, posibles duplicados y datos bibliográficos por revisar, avisos de la última composición con origen y versión, navegación comprobada y edición bibliográfica desde el panel. Los avisos anteriores se marcan al editar; un fallo conserva el último PDF válido. Alcance y límites en [DOCUMENT_REVIEW.md](DOCUMENT_REVIEW.md).

La revisión local 0.9.1 aplica el estudio de Overleaf a los diagnósticos: contexto multilínea, más avisos reconocidos, deduplicación por ubicación y separación de cancelación/tiempo agotado con registro parcial. Implementación propia en Swift, sin servicios ni dependencias nuevas. Ver [OVERLEAF_REVIEW.md](research/OVERLEAF_REVIEW.md).

La entrega local 0.10.0 integra una vista matemática rápida nativa y un buscador de símbolos/fragmentos con favoritos y recientes. Mantiene el editor estructurado, la prueba Tectonic y el esquema 5 existente. Alcance, medidas y límites en [MATH_TOOLS.md](MATH_TOOLS.md).

La entrega local 0.11.0 incorpora N3: guía de ancho, medidas del PDF actual y propuestas explícitas de distribución en líneas. Conserva el contenido matemático y permite deshacer; una estimación nativa no se presenta como una medida editorial. Ver [EQUATION_WIDTH.md](EQUATION_WIDTH.md).

La entrega local 0.12.0 incorpora N4/N5: Tectonic incluido y comprobado, preparación explícita de recursos y catálogo con pruebas propias independientes del documento activo. Instalada 0.12.0 build 17; 191 pruebas funcionales regulares y ensayos editoriales/de caché documentados. El alcance y los límites de instalación/validación se registran en [RUNTIME_AND_TEMPLATES.md](RUNTIME_AND_TEMPLATES.md).

La entrega 0.13.0 incorpora escritura, historial local, notas portables, anotaciones PDF comprobadas, Markdown, ZIP editorial y ficha de citas. [Guía y límites](WRITING_AND_EXCHANGE.md). No declara la versión 1.0 ni cierra la matriz completa de requisitos.

La actualización 0.13.1 incorpora las correcciones de identidad, numeración, datos bibliográficos, cancelación y recuperación, junto al índice semántico por render. La revisión verificó 221 pruebas funcionales y preservó el formato .nab. [Informe de calidad](quality/README.md). El alcance pendiente de la matriz se conserva.

| Código | Prioridad | Estado de esta entrega |
| --- | --- | --- |
| OBJ-01 | P0 | Parcial; ver LIMITATIONS.md. |
| OBJ-02 | P0 | Parcial; ver LIMITATIONS.md. |
| OBJ-03 | P0 | Parcial; ver LIMITATIONS.md. |
| OBJ-04 | P0 | Parcial; ver LIMITATIONS.md. |
| OBJ-05 | P0 | Parcial; ver LIMITATIONS.md. |
| OBJ-06 | P1 | Pendiente / alcance posterior. |
| INI-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| INI-02 | P0 | Implementado; consultar evidencia en TESTING.md. |
| INI-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| INI-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| INI-05 | P0 | Implementado; consultar evidencia en TESTING.md. |
| INI-06 | P1 | Pendiente / alcance posterior. |
| INI-07 | P1 | Pendiente / alcance posterior. |
| INI-08 | P1 | Pendiente / alcance posterior. |
| INI-09 | P0 | Implementado; consultar evidencia en TESTING.md. |
| PRO-01 | P1 | Pendiente / alcance posterior. |
| PRO-02 | P1 | Pendiente / alcance posterior. |
| PRO-03 | P1 | Pendiente / alcance posterior. |
| PRO-04 | P1 | Pendiente / alcance posterior. |
| ED-01 | P0 | Implementado para tablas y ecuaciones: doble clic en el documento y navegación por teclado. Las propiedades del objeto siguen en el inspector. |
| ED-02 | P0 | Implementado; consultar evidencia en TESTING.md. |
| ED-03 | P0 | Implementado: páginas orientativas según papel y navegación; PDF con navegación de páginas finales y zoom propio. |
| ED-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| ED-05 | P0 | Implementado: conservación de selección/cursor entre vistas y posición geométrica del PDF al recomponer; SyncTeX permite localizar el párrafo en ambos sentidos. Alcance en SYNCTEX.md. |
| ED-06 | P0 | Implementado; consultar evidencia en TESTING.md. |
| ED-07 | P0 | Implementado; consultar evidencia en TESTING.md. |
| ED-08 | P0 | Implementado; consultar evidencia en TESTING.md. |
| ED-09 | P0 | Implementado; consultar evidencia en TESTING.md. |
| ED-10 | P1 | Pendiente / alcance posterior. |
| UI-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| UI-02 | P0 | Implementado: acciones de énfasis, enlace, estilo y cita en contexto nativo de selección y barra semántica. |
| UI-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| UI-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| UI-05 | P0 | Implementado; consultar evidencia en TESTING.md. |
| UI-06 | P0 | Implementado; consultar evidencia en TESTING.md. |
| UI-07 | P0 | Implementado; consultar evidencia en TESTING.md. |
| UI-08 | P1 | Pendiente / alcance posterior. |
| UI-09 | P0 | Parcial: controles nativos y árbol AX inspeccionado; auditoría completa pendiente. |
| TXT-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| TXT-02 | P0 | Implementado; consultar evidencia en TESTING.md. |
| TXT-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| TXT-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| TXT-05 | P0 | Implementado: fragmento portable con imágenes, objetos, referencias y UUID reconectados; pruebas entre documentos. |
| TXT-06 | P0 | Implementado para RTF compatible normalizado y degradación a texto; adjuntos externos sin dependencia se identifican. |
| TXT-07 | P0 | Implementado; consultar evidencia en TESTING.md. |
| TXT-08 | P1 | Parcial: conteo de palabras y páginas del PDF presentes; faltan caracteres y estadísticas completas de avance. |
| BUS-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| BUS-02 | P0 | Implementado; consultar evidencia en TESTING.md. |
| BUS-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| BUS-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| BUS-05 | P1 | Pendiente / alcance posterior. |
| BUS-06 | P2 | Pendiente / alcance posterior. |
| ORT-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| ORT-02 | P0 | Implementado; consultar evidencia en TESTING.md. |
| ORT-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| ORT-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| ORT-05 | P1 | Pendiente / alcance posterior. |
| ORT-06 | P2 | Pendiente / alcance posterior. |
| ORT-07 | P0 | Implementado; consultar evidencia en TESTING.md. |
| TAB-01 | P0 | Implementado: cuadrícula visual y controles de filas/columnas. |
| TAB-02 | P0 | Implementado: cuadrícula nativa, Tab/⇧Tab/Intro/Esc y acciones sobre la fila o columna activa. Incluye reordenar y deshacer. |
| TAB-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| TAB-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| TAB-05 | P0 | Implementado: académico, simple y cuadrícula con reglas distintas en LaTeX; tabularx ajusta tablas cortas y longtable distribuye las extensas con encabezados repetidos. |
| TAB-06 | P1 | Implementado para rangos TSV de hojas de cálculo: ⌘V, celdas entre comillas, expansión hasta 200 × 30 y un solo deshacer. HTML tabular y celdas combinadas pendientes. |
| TAB-07 | P1 | Parcial: tablas extensas con paginación y encabezados repetidos en PDF; faltan celdas combinadas y cobertura de variantes complejas. |
| FIG-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| FIG-02 | P0 | Implementado mediante controles visuales de ancho/alineación y reemplazo, conservando proporción; tiradores directos pendientes como mejora. |
| FIG-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| FIG-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| FIG-05 | P0 | Implementado; consultar evidencia en TESTING.md. |
| FIG-06 | P1 | Pendiente / alcance posterior. |
| FIG-07 | P2 | Pendiente / alcance posterior. |
| EQ-01 | P0 | Implementado: editor visual junto a la fórmula, estructuras anidadas y prueba de Tectonic bajo demanda. |
| EQ-02 | P0 | Implementado; consultar evidencia en TESTING.md. |
| EQ-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| EQ-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| EQ-05 | P1 | Implementado: matrices y líneas alineadas editables, símbolos y exportación LaTeX. |
| EQ-06 | P1 | Pendiente / alcance posterior. |
| INS-01 | P0 | Implementado: enlace, nota, cita extensa, salto de página y separador semántico. |
| INS-02 | P1 | Implementado: índice, listas de figuras y tablas y anexos. Numeración derivada del documento y páginas definitivas en LaTeX; schema 4 para las listas nuevas. |
| INS-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| INS-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| INS-05 | P0 | Implementado: advertencia de destino ausente y navegación al objeto desde Revisar documento; incluye invalidación tras editar. |
| PL-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| PL-02 | P0 | Implementado: siete entradas integradas, incluido artículo en dos columnas; clases reales article/report/book/letter con evidencia de composición. |
| PL-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| PL-04 | P0 | Implementado: catálogo, duplicación, personalización, restauración, baja y selección predeterminada para nuevos documentos. |
| PL-05 | P0 | Implementado con compatibilidad progresiva: mapeo de archivos individuales y ZIP con clase/recursos originales, campos y diagnóstico. Dependencias LuaLaTeX/Biber y macros no cubiertas siguen limitadas. |
| PL-06 | P0 | Implementado con clasificación y diagnóstico según importación. El análisis no ejecuta el paquete; la composición ZIP interpreta TeX bajo aislamiento. No se declara compatibilidad universal. |
| PL-07 | P1 | Pendiente / alcance posterior. |
| PL-08 | P0 | Implementado; consultar evidencia en TESTING.md. |
| PL-09 | P0 | Implementado; consultar evidencia en TESTING.md. |
| EST-01 | P0 | Implementado: familia incluida, tamaño, interlineado, márgenes, numeración, encabezado y pie según clase. |
| EST-02 | P0 | Implementado; consultar evidencia en TESTING.md. |
| EST-03 | P0 | Implementado: excepciones documentales y bloqueo de diseño completo o por propiedades. |
| EST-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| EST-05 | P0 | Implementado; consultar evidencia en TESTING.md. |
| EST-06 | P1 | Parcial: duplicación y variantes personales presentes; exportación/importación dedicada de plantillas personales pendiente. |
| DOC-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| DOC-02 | P0 | Implementado: papel, márgenes uniformes o por lado, una/dos columnas, cuerpo, interlineado, sangría y espacio entre párrafos. |
| DOC-03 | P0 | Implementado: portada, índice, numeración, anexos, encabezado y pie en la composición real. |
| DOC-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| DOC-05 | P0 | Implementado; consultar evidencia en TESTING.md. |
| DOC-06 | P0 | Implementado; consultar evidencia en TESTING.md. |
| REF-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| REF-02 | P0 | Implementado; consultar evidencia en TESTING.md. |
| REF-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| REF-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| REF-05 | P0 | Implementado; consultar evidencia en TESTING.md. |
| REF-06 | P1 | Parcial: posibles duplicados por DOI o título/autores/año en la revisión local. Colecciones, etiquetas y filtros avanzados pendientes. |
| REF-07 | P0 | Implementado; consultar evidencia en TESTING.md. |
| REF-08 | P0 | Implementado con límites: revisión previa, @string, concatenación, herencia y metadata original conservada en .nab/CSL-JSON; campos no interpretados advertidos. Ver BIBLIOGRAPHY.md. |
| REF-09 | P1 | Pendiente / alcance posterior. |
| REF-10 | P0 | Implementado; consultar evidencia en TESTING.md. |
| REF-11 | P1 | Pendiente / alcance posterior. |
| CIT-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| CIT-02 | P0 | Implementado: formas narrativas calculadas por CSL, grupos de fuentes, localizadores y afijos; actualización de citas previas al desambiguar. Pruebas con cuatro estilos, instituciones y autor ausente. |
| CIT-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| CIT-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| CIT-05 | P0 | Implementado; consultar evidencia en TESTING.md. |
| CIT-06 | P0 | Implementado; consultar evidencia en TESTING.md. |
| CIT-07 | P1 | Pendiente / alcance posterior. |
| CIT-08 | P2 | Pendiente / alcance posterior. |
| NAB-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| NAB-02 | P0 | Implementado; consultar evidencia en TESTING.md. |
| NAB-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| NAB-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| NAB-05 | P0 | Implementado; consultar evidencia en TESTING.md. |
| NAB-06 | P0 | Implementado; consultar evidencia en TESTING.md. |
| NAB-07 | P0 | Implementado; consultar evidencia en TESTING.md. |
| GUA-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| GUA-02 | P0 | Implementado; consultar evidencia en TESTING.md. |
| GUA-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| GUA-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| GUA-05 | P0 | Implementado; consultar evidencia en TESTING.md. |
| GUA-06 | P0 | Implementado; consultar evidencia en TESTING.md. |
| GUA-07 | P1 | Pendiente / alcance posterior. |
| GUA-08 | P0 | Implementado; consultar evidencia en TESTING.md. |
| EXP-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| EXP-02 | P0 | Implementado; consultar evidencia en TESTING.md. |
| EXP-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| EXP-04 | P1 | Pendiente / alcance posterior. |
| EXP-05 | P1 | Pendiente / alcance posterior. |
| EXP-06 | P2 | Pendiente / alcance posterior. |
| EXP-07 | P0 | Implementado: PDF bajo demanda o tras una pausa, composición fuera de la escritura y cancelable; SyncTeX añade navegación por párrafo sin compilar por cada tecla. |
| EXP-08 | P0 | Implementado; consultar evidencia en TESTING.md. |
| EXP-09 | P0 | Implementado; consultar evidencia en TESTING.md. |
| EXP-10 | P0 | Implementado; consultar evidencia en TESTING.md. |
| EXP-11 | P0 | Implementado; consultar evidencia en TESTING.md. |
| VIS-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| VIS-02 | P0 | Implementado; consultar evidencia en TESTING.md. |
| VIS-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| VIS-04 | P0 | Parcial: colores semánticos y foco nativo; auditoría de contraste completa pendiente. |
| VIS-05 | P0 | Implementado; consultar evidencia en TESTING.md. |
| VIS-06 | P0 | Implementado; consultar evidencia en TESTING.md. |
| VIS-07 | P0 | Parcial: activos 16–1024 generados e inspección de familia; revisión óptica completa pendiente. |
| VIS-08 | P0 | Implementado; consultar evidencia en TESTING.md. |
| VIS-09 | P0 | Parcial: todas las ventanas básicas; algunas propiedades avanzadas pendientes. |
| VIS-10 | P0 | Implementado; consultar evidencia en TESTING.md. |
| VIS-11 | P0 | Implementado; consultar evidencia en TESTING.md. |
| VIS-12 | P0 | Implementado con el destino comprobado de la familia: https://ko-fi.com/C0C51WQ1T0. Se conserva frente al alias anterior del documento base, según la instrucción de identidad del autor. |
| VIS-13 | P0 | Implementado; consultar evidencia en TESTING.md. |
| VIS-14 | P1 | Implementado documentalmente: BRAND.md, fuentes editables del icono, procedimientos de portada y avisos de terceros presentes. |
| VIS-15 | P0 | Parcial: capturas claro/oscuro; revisión completa de Finder y Dock pendiente. |
| VIS-16 | P0 | Parcial: español y catálogo base; mensajes dinámicos e inglés pendientes. |
| CAL-01 | P0 | Implementado; consultar evidencia en TESTING.md. |
| CAL-02 | P0 | Implementado; consultar evidencia en TESTING.md. |
| CAL-03 | P0 | Implementado; consultar evidencia en TESTING.md. |
| CAL-04 | P0 | Implementado; consultar evidencia en TESTING.md. |
| CAL-05 | P0 | Parcial: accesibilidad nativa; auditoría manual con VoiceOver pendiente. |
| CAL-06 | P0 | Parcial: almacenamiento de 150.000 palabras y 40 ediciones sobre 51.000 palabras medidos en M1/8GB; falta perfil sostenido con ventana y energía. |
| CAL-07 | P0 | Implementado; consultar evidencia en TESTING.md. |
| CAL-08 | P0 | Implementado; consultar evidencia en TESTING.md. |
| CAL-09 | P0 | Implementado; consultar evidencia en TESTING.md. |

Revisión documental y de código del 1 de noviembre de 2026: [informe y bases de GitHub](REQUIREMENTS_REVIEW_GITHUB.md), [matriz completa de revisión](REQUIREMENTS_REVIEW.csv). Se corrigen rótulos desactualizados y se documenta el diagnóstico de citas narrativas; no se presenta como una nueva validación integral de interfaz.

## Lote 0.3.0

Edición directa de tablas, importación bibliográfica revisable con conservación de originales, sello simplificado y catálogo español externo. Publicación AGPL-3.0-or-later autorizada por el autor. Accesibilidad integral y demás pendientes se mantienen para una fase posterior por decisión del usuario. El alcance no certifica todo P0.

## Lote 0.4.0 — paquetes editoriales

El ZIP configura una plantilla con clase y recursos originales, entrada automática y selector de variantes, campos editoriales, bibliografía de la revista, persistencia portable schema 2 y exportación con copia íntegra de originales. Tectonic se ejecuta bajo aislamiento adicional para estos paquetes. Validado con clases sintéticas independientes del nombre de revista y con el ZIP Springer aportado por el usuario. LuaLaTeX/Biber y compatibilidad con cualquier macro o flujo editorial no se declaran resueltos; ver TEMPLATE_PACKAGES.md.

## Cierre gráfico 0.4.1

Importación, campos editoriales, creación directa de documento, escritura del párrafo, PDF real, guardado/reapertura y recomposición sin red comprobados en la app. Se corrigieron los detalles encontrados y pasaron 67 pruebas locales y CI. Ver TESTING.md para el alcance y los límites de esta evidencia.


## Lote 0.5.0 — formatos y vistas configurables

Escritura orientativa y Editor + PDF real disponibles junto a la vista PDF completa. Actualización automática opcional tras una pausa, con cancelación y sin red implícita. Columnas, separación y márgenes por lado en diseños libres; pistas tipográficas de la clase para edición. Tres ZIP adicionales compuestos y CJS diagnosticado como incompleto. Ver EDITOR_MODES.md y TEMPLATE_PACKAGES.md. La edición directa del PDF y la compatibilidad universal con clases editoriales no se declaran implementadas.

Prueba nativa de 0.5.0: las tres vistas, apariencia clara/oscura, importación de los cuatro ZIP y actualización automática/manual verificadas. 86 pruebas pasan con motor real y backend nativo. La revisión señaló el reparto inicial del modo combinado; está corregido, probado con AppKit y recapturado. El revisor puntuó ese arreglo como resuelto.

## Lote 0.6.0 — citas, rangos y listas

Las citas narrativas usan las formas de nombre de citeproc-js y aplican todas las revisiones de desambiguación. Los rangos TSV se pegan en la celda activa, amplían la tabla dentro de 200 filas/30 columnas y se deshacen como una transacción. Las listas de figuras y tablas tienen nodos propios, vista derivada en el editor y comandos LaTeX con referencias de página; las continuaciones de tablas extensas no duplican entradas. La reapertura y recuperación conservan schema 4 y UUID. La revisión de requisitos de 0.5.0 se conserva como diagnóstico histórico; no se han adoptado sus otras dependencias candidatas.

## Lote 0.7.0 — navegación SyncTeX

Se conecta el párrafo seleccionado con la posición del PDF y se vuelve al editor mediante ⌘-clic. Cada composición tiene su mapa de UUID independiente. Las consultas atrasadas y los PDF desactualizados no cambian la selección. Se conserva la posición geométrica del visor al recomponer el mismo documento. El lector oficial MIT se integra de forma nativa; no se incorpora un servicio remoto. El alcance y las regiones sin destino están documentados en SYNCTEX.md.
