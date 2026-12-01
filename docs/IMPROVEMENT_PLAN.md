# Plan de mejoras de Naberius

Plan iniciado el 4 de noviembre de 2026 sobre la versión 0.7.0, commit `68941f9d5cd3a0fa8fbab5f363bead3a0b392406`. Estado N4/N5 actualizado el 30 de noviembre de 2026 para la entrega local 0.12.0, build 17. Este plan organiza las mejoras conversadas; los estados reales se registran en [STATUS.md](STATUS.md) y la evidencia en [TESTING.md](TESTING.md). No declara implementadas las etapas futuras.

## Resultado buscado

Escribir un documento académico, editar sus ecuaciones/tablas y obtener su PDF con la menor interrupción posible. La aplicación sigue siendo nativa para macOS, local y utilizable sin cuenta. LaTeX conserva la autoridad sobre la composición final; las vistas de escritura orientan y permiten editar.

Se combinan las conclusiones de [Typora](research/TYPORA_REVIEW.md) y [Cortex, LaTeX Workshop, Continue y Serendipity](research/CORTEX_ECOSYSTEM_REVIEW.md), contrastadas con los [requisitos](REQUIREMENTS.md). Son referencias de comportamiento y patrones; no implican incorporar sus aplicaciones o dependencias completas.

La revisión del 29 de noviembre añade el estudio de [Overleaf](research/OVERLEAF_REVIEW.md): la primera adaptación, 0.9.1, refuerza los diagnósticos y el control de composición del lote 3. La segmentación de conteos y la claridad del archivo principal quedan como referencias para los lotes 4 y 5, sin declararlos terminados.

## Orden de trabajo

| Lote | Resultado para el usuario | Prioridad | Dependencia | Estado actual |
| --- | --- | --- | --- | --- |
| 0 | Resumen / abstract accesible y editable | Corrección inmediata | Base actual | Corregido y verificado localmente en 0.7.1 |
| 1 | Ecuaciones anidadas y matrices en contexto | Alta | Lote 0 cerrado | Implementado localmente en 0.8.0 |
| 2 | Tablas operadas desde la celda activa | Alta | Base actual; entrega después de 1 | Implementado localmente en 0.8.0 |
| 3 | Revisión local y diagnósticos que llevan al problema | Alta | Base actual; entrega después de 2 | Implementado localmente; recorrido de pantalla pendiente |
| 4 | Escritura estable y conteo de selección | Media | Base actual | Pendiente |
| 5 | Plantillas con previsualización y compatibilidad claras | Media | Diagnósticos del lote 3 | Implementado localmente en 0.12.0 (N5); interacción física pendiente |
| 6 | Intercambio Markdown; evaluación separada de DOCX | Posterior | Modelo semántico estabilizado en 1–2 | Pendiente |
| 7 | Compatibilidad editorial adicional: LuaLaTeX / Biber | Condicionada | Lotes 3 y 5; prueba técnica aislada | Pendiente de viabilidad |

El orden prioriza las limitaciones del trabajo académico frente a las opciones complementarias. Se entrega y verifica cada lote por separado. No se fijan fechas ni números de versión antes de terminar una entrega consistente.

## 0. Corregir el acceso al resumen / abstract

**Problema observado por el usuario:** no encuentra cómo modificar el abstract en opciones ni en el espacio principal. La base almacena el resumen y lo compone, pero lo expone dentro de General y el inspector puede permanecer asociado al objeto seleccionado.

**Entrega:** acceso directo «Resumen / Abstract…» en Documento y «Resumen» en la barra principal; editor multilínea amplio con etiqueta permanente. «Propiedades» abre siempre el documento. Mantener independientes los resúmenes por idioma que detecta una plantilla. Si no hay correspondencia con un campo editorial, permitir conservar el texto e indicar claramente que esa plantilla no lo incorpora al PDF.

**Aceptación:** abrir el editor aunque haya una ecuación/tabla seleccionada o esté visible el PDF; editar, deshacer/rehacer, guardar/reabrir `.nab` y comprobar el texto nuevo en un PDF real. Cubrir entorno `abstract`, macro `abstract`, variantes bilingües y ausencia de correspondencia. Sin migración del formato para esta corrección. En las macros editoriales, normalizar los saltos solo al generar su argumento: el `.nab` conserva el texto original y el editor explica la salida en un párrafo. Los entornos abstract conservan su tratamiento de párrafos.

## 1. Matemática visual y edición en contexto

**Base existente:** operaciones visuales básicas, numeración/referencias y composición de ecuaciones con Tectonic. En 0.7.1, el modelo era plano.

**Entrega por pasos:**

1. Representación estructurada de expresiones: secuencias, fracciones, raíces, potencias/subíndices y operadores con límites que admitan otros elementos dentro. Matrices con dimensiones y celdas editables.
2. Lectura de ecuaciones antiguas, conversión sin pérdidas a la nueva representación y esquema `.nab` compatible con el versionado del proyecto. Conservar UUID de la ecuación y sus referencias.
3. Controles junto a la fórmula dentro del editor. Navegar entre partes/celdas con teclado y volver al párrafo conservando selección. El inspector mantiene las propiedades detalladas.
4. Representación desde la misma estructura hacia LaTeX; reutilizar las imágenes compuestas y mostrar cuándo falta actualizar la prueba. Alineación multirrenglón como segundo sublote de matemática.

**Aceptación:** editar visualmente una fracción dentro de una raíz, una potencia de una fracción y matrices 2 × 2 / 3 × 3; guardar/reabrir, deshacer/rehacer y copiar entre documentos sin perder estructura o destinos. Componer pruebas reales en línea y en bloque. Verificar documentos antiguos y entradas incompletas sin corrupción.

**Límite:** el código LaTeX avanzado de EQ-06 conserva prioridad posterior. No se añade MathJax para imitar una apariencia; primero se utiliza el motor existente. Cualquier alternativa de previsualización requiere una necesidad y un beneficio medidos, con todos sus recursos locales.

**Trazabilidad:** D-01/D-04, EQ-01–05, NAB-03/04, GUA-01–03.

## 2. Tablas desde la posición activa

**Base existente:** cuadrícula nativa dentro del documento, barra contextual, Tab/⇧Tab/Intro/Esc, pegado de rangos, encabezados y control de tablas extensas en PDF.

**Entrega:** insertar antes/después y eliminar la fila/columna activa; mover filas/columnas con acciones de menú/teclado y después mediante arrastre. Conservar UUID de filas/columnas, contenido, encabezado, referencias y selección. Aclarar en los controles qué fila/columna se modificará.

**Aceptación:** modificar una fila intermedia sin afectar la última; reordenar y deshacer en una sola operación; probar primera/última fila y columna, encabezado y límites actuales de tamaño. Pegar un rango después de reordenar y guardar/reabrir conservando sus celdas. Componer una tabla larga con encabezado repetido y un artículo de dos columnas sin pérdida de contenido.

**Límite:** celdas combinadas son un sublote posterior de TAB-07, con equivalencia de edición/exportación propia. No se incluyen automáticamente por añadir arrastre.

**Trazabilidad:** TAB-02–07, ED-05/06, NAB-03.

## 3. Revisión local y diagnósticos accionables

**Base existente:** detección de referencias ausentes, informe de importación bibliográfica y resumen/registro de composición. La mejora reúne resultados y permite llegar a su origen.

**Entrega:** una vista «Revisar documento» con errores y avisos que permitan localizar el bloque o registro. Analizar referencias cruzadas sin destino, posibles duplicados bibliográficos y campos insuficientes según el tipo de fuente. Interpretar avisos de composición relevantes: referencias/citas sin resolver, recurso o glifo ausente y desborde.

Los diagnósticos llevan origen y versión del documento. Los de TeX se asocian a los archivos/UUID generados antes de limpiar temporales, incluso cuando la composición falla. Si no hay correspondencia comprobable, ofrecer explicación y registro; no llevar al usuario a un párrafo aproximado como si fuera el origen exacto.

**Aceptación:** abrir una referencia rota y llegar a su objeto; distinguir una obra incompleta de otra que legítimamente no tiene DOI/autor personal; mostrar posibles duplicados sin fusionarlos automáticamente. Reproducir un fallo de compilación y un aviso de desborde con ubicación comprobable. Invalidar o marcar diagnósticos anteriores después de editar. Un fallo conserva documento y último PDF válido.

**Límite:** reglas locales, sin IA ni consultas automáticas de DOI. Las sugerencias requieren elección del usuario; no inventan metadatos ni corrigen contenido académico por sí solas.

**Trazabilidad:** INS-05, REF-06/08/10, OBJ-03, CAL-03/07/08.

## 4. Escritura estable y detalles discretos

**Entrega:** máquina de escribir opcional integrada en concentración y detalle del contador con palabras/caracteres de documento y selección. Empezar por escritura continua. Verificar páginas y Editor + PDF antes de ampliar el mismo comportamiento a esas combinaciones; el visor PDF conserva su navegación independiente.

**Aceptación:** mantener el cursor en una franja estable al escribir; no forzar el desplazamiento cuando se selecciona o se navega manualmente; entrar/salir de tablas y ecuaciones sin saltos inesperados. Desactivar la opción restaura navegación normal. Conteo correcto con español, Unicode y selección parcial. Mostrar el detalle bajo demanda.

**Límite:** la atenuación de otros párrafos es un experimento secundario. No se añade un modo nuevo que duplique concentración ni seguimiento del PDF por cada pulsación.

**Trazabilidad:** D-03, ED-05, TXT-08, CAL-06/07. Máquina de escribir es una mejora nueva conversada, no un requisito antiguo ya satisfecho.

## 5. Plantillas más claras

**Estado local 0.12.0 (N5):** catálogo integrado/importado/personal, referencia incluida identificada, miniatura esquemática y prueba PDF local diferenciadas. Entrada principal, clase, motor, bibliografía y recursos se muestran antes de aplicar. La prueba tiene clave de validez y límites de caché; se genera bajo acción expresa. [Alcance y evidencia](RUNTIME_AND_TEMPLATES.md). El recorrido físico de interacción sigue pendiente.

**Entrega:** distinguir visualmente «referencia incluida», «ejemplo compuesto localmente» y miniatura genérica. Mostrar compatibilidad y recurso/motor faltante antes de aplicar. Generar una prueba local solo bajo acción explícita y reutilizarla mientras corresponda a esa versión del paquete. Simplificar el acceso a campos de la revista.

**Aceptación:** revalidar los ZIP aportados por el usuario (Springer, IEEE, CJS, JIMIS y MECS), conservando originales, recursos y plantilla efectiva en `.nab`. Los resultados se registran por paquete; una clase ausente o dependencia no soportada no recibe etiqueta de compatibilidad completa. Aplicar una plantilla no cambia silenciosamente documentos anteriores ni borra contenido.

**Límite:** ninguna descarga al abrir el catálogo ni instalación de herramientas desde un ZIP. La compatibilidad no depende de reconocer el nombre de una revista.

**Trazabilidad:** D-06/07, PL-04–09, NAB-02/05.

## 6. Intercambio de documentos

**6A — Markdown:** exportar desde el modelo del documento, con imágenes locales y rutas relativas. Definir correspondencias de títulos, listas, énfasis, enlaces, tablas y matemática. Mostrar antes de exportar qué citas, notas, numeración, combinaciones de tabla o estilos editoriales no tienen equivalencia completa. El `.nab` original permanece como fuente del documento.

**Aceptación:** mover la carpeta exportada y comprobar texto/imágenes/enlaces; verificar caracteres reservados y saltos de línea; revisar una matriz y una referencia sin inventar una equivalencia de numeración. No se promete ida y vuelta fiel desde cualquier editor Markdown.

**6B — DOCX:** evaluar una conversión local separada, con preservación de estructura e informe de diferencias. Solo incorporar una dependencia si facilita de forma clara la tarea y funciona bajo demanda, sin servicio residente. Esta decisión no retrasa 6A ni modifica el PDF LaTeX.

**Trazabilidad:** OBJ-06, EXP-04 y portabilidad. Markdown es una mejora nueva conversada.

## 7. Motores editoriales adicionales, condicionado a viabilidad

**Objetivo:** resolver paquetes reales que requieren LuaLaTeX o Biber, sin imponerlos a quien solo necesita el motor actual.

**Primer entregable:** prueba aislada con una herramienta local ya instalada o seleccionada explícitamente y una plantilla que demuestre la necesidad. Resolver pasos permitidos, cancelación, directorios de trabajo y asociación de diagnósticos. Mantener el aislamiento de archivos/procesos y los originales del ZIP.

**Aceptación para incorporarlo:** PDF reproducible con recursos preparados y sin red; cancelación comprobada; registro comprensible de motor/dependencias; ninguna ejecución arbitraria indicada por el paquete. Medir tiempo y consumo de la receta en el equipo de referencia.

**Criterio de descarte:** si exige desactivar aislamiento, instalación compleja o un costo desproporcionado para la mejora demostrada, conservar el diagnóstico de incompatibilidad y la exportación de fuentes. No se incorpora una integración incompleta para ampliar artificialmente el catálogo.

**Trazabilidad:** PL-05–07/09, CAL-06/07.

## Condiciones comunes de cada entrega

- Conservar SwiftUI/AppKit, macOS 14+, Apple Silicon y los UUID/documentos existentes. Las operaciones costosas quedan fuera del actor principal y son cancelables cuando corresponde.
- Probar escritura, guardado, reapertura y composición de los casos afectados sin conexión. El paquete 0.12.0 incluye el ejecutable Tectonic; sus paquetes y fuentes TeX requieren preparación explícita previa. Una dependencia ausente se informa; no se descarga de forma automática.
- No compilar por cada tecla. Reutilizar resultados con claves que contemplen los datos de los que dependen y limitar cachés/procesos/temporales.
- Establecer una medición previa y posterior en el mismo M1/8 GB cuando esté disponible: documento corto, documento extenso y documento con objetos. Registrar memoria y respuesta de edición por separado de la duración de composición/guardado. Las cifras son de ese escenario, no garantías generales.
- Verificar las tres vistas existentes: Escritura, Editor + PDF y PDF; conservar selección y navegación SyncTeX. No prometer equivalencia píxel por píxel del lienzo editable con la página compuesta.
- Mantener marca, tipografía documental y colores semánticos de macOS, ambas apariencias, autoría «Creado por Sebastián Pastén F.» y Ko-fi de la familia. Las referencias de Serendipity se aplican solo si mejoran detalles de lectura sin reemplazar la identidad.
- Externalizar las cadenas nuevas. Completar cadenas españolas dinámicas restantes en el lote que las toque; no ampliar esta tarea a una traducción integral al inglés.
- Para cambios de datos, comprobar ida y vuelta, corrupción y recuperación afectadas. Para cambios de composición, producir PDF real. Para interacción, revisar en pantalla y distinguir lo pendiente si falta acceso.
- Usar Swift Testing para pruebas unitarias/integración. Ejecutar la batería adecuada y el empaquetado del proyecto; documentar evidencia en TESTING y estado real en STATUS. No marcar un lote completo con solo un botón o una prueba del modelo.

## Queda fuera de este ciclo

La accesibilidad integral sigue aplazada por decisión del usuario; se conservan controles y navegación nativos al desarrollar. También quedan fuera colaboración/nube, cuentas, descargas de plantillas al activar y agentes de IA. Una IA futura se evalúa únicamente si es local, opcional, sencilla y su utilidad/consumo están demostrados. Las etapas descritas no la requieren.

## Siguiente entrega concreta

La corrección del resumen quedó cerrada localmente en 0.7.1, con 115 pruebas y verificación del PDF MECS tras guardar/reabrir. La entrega local 0.8.0 incorpora los lotes 1 y 2. El lote 3 incorpora el panel local descrito en [DOCUMENT_REVIEW.md](DOCUMENT_REVIEW.md). Las reglas, navegación y composición real tienen pruebas; el recorrido físico completo de la nueva interfaz sigue pendiente por el entorno de control de pantalla.

## Ampliación N1/N2 — 30 de noviembre de 2026

0.10.0 entrega la vista rápida nativa y las herramientas matemáticas del estudio de repositorios. La prueba real de Tectonic se conserva. [Guía y alcance](MATH_TOOLS.md). La asistencia a fórmulas anchas (N3) llegó en 0.11.0 local, con el alcance descrito a continuación. N4 y N5 se entregan localmente en 0.12.0 con el alcance registrado más abajo; el lote 4 conserva su estado pendiente. N1/N2/N3 no implican por sí mismos el cierre de esos trabajos.

### Estudio complementario: N3, fórmulas anchas (0.11.0 local)

Guía de columna, estimación nativa y medidas de la composición actual; propuestas de dos/tres líneas bajo confirmación explícita y deshacer. No corta estructuras ni corrige contenido académico. [Alcance y evidencia](EQUATION_WIDTH.md). N4 y N5 tienen implementación y evidencia local en 0.12.0; conservan los límites de distribución e interacción física descritos a continuación.


## Ampliación N4/N5 — 0.12.0 local, build 17

**N4, motor y recursos:** el bundle incorpora Tectonic oficial 0.17.0 arm64 con pin de versión y SHA-256, comprobación de arquitectura/versión/integridad y manifiesto actualizado después de firmar el motor anidado. Las descargas de recursos siguen siendo expresas. Un clon del bundle, ejecutado con un auxiliar de desarrollo sin ruta de Codex y con `PATH=/usr/bin:/bin`, produjo PDF con red denegada; el manifiesto alterado se rechazó antes de componer. La prueba de primera caché vacía pasó de recursos ausentes a preparación expresa y PDF posterior sin red. Falta verificar instalación física en otro Mac; la firma local ad hoc no sustituye Developer ID ni notarización.

**N5, catálogo y pruebas:** distingue referencia PDF del ZIP, miniatura esquemática y prueba local; muestra entrada, clase, motor, bibliografía y recursos. La prueba sintética conserva documento, selección, plantilla activa y deshacer. La clave contempla paquete completo, motor, revisión de prueba y estado de caché TeX, con integridad del PDF y retención limitada. Cambiar de plantilla o cancelar impide publicar un resultado anterior incluso después de la última suspensión; hay casos deterministas para carga y generación.

Se revalidaron Springer, IEEE, JIMIS y MECS con PDF real; CJS conserva diagnóstico de clase ausente. LuaLaTeX/Biber siguen fuera del soporte. La batería completa cerrada tras corregir la publicación ejecutó 190 pruebas funcionales (123 Core + 67 App); los informes 125/71 incluyen 2/4 omisiones optativas. Esa cifra precede al ajuste final del probe de revisión 2 y la indicación del número de avisos. La revisión 2 usa Alfa/Beta en texto y griego en matemática, e invalida la caché anterior. Los resultados posteriores y el cierre de ese ajuste tienen su estado en [TESTING.md](TESTING.md), sin anticipar su cierre.

La revisión independiente emitió `ship` limitado al P2 resuelto, las pruebas, capturas y código revisados. Las siete capturas son renders de vistas nativas `NSHostingView` con datos de prueba posteriores a la corrección; no son interacción física. [Índice de evidencia y procedencia](runtime-catalog/README.md). La extensión usa el sistema nativo existente, sin tokens nuevos; DESIGN/BRAND/design.json mantienen sus registros históricos.

**Pendiente después de esta entrega:** recorrido físico del catálogo/configuración y teclado, instalación en otro Mac y verificaciones de distribución; además del lote 4, intercambio de documentos y viabilidad de motores adicionales ya descritos. La accesibilidad integral mantiene el aplazamiento acordado. N4/N5 locales no declaran completa la versión 1.0 ni reducen a cero los pendientes del producto.

## Cierre acotado de pendientes — 0.13.0, 1 de diciembre de 2026

Lote 4: conteos del cuerpo/selección/resumen y seguimiento opcional en Concentración continua. Lote 6A: Markdown con recursos relativos e informe de diferencias. N6: historial explícito con nombre, retención y apertura como copia; comparación de cantidades. N7: notas portables y copia PDF con comentarios según SyncTeX vigente. N8: ZIP editorial con inventario, licencias, hashes y comprobación. N9: ficha de citas con edición local y múltiples registros. [Uso y límites](WRITING_AND_EXCHANGE.md).

DOCX y LuaLaTeX/Biber quedan fuera de esta entrega por su complejidad de conversión/distribución y aislamiento; no se añaden dependencias para simular compatibilidad. Accesibilidad integral sigue aplazada. El recorrido físico completo y la instalación en otro Mac continúan pendientes de validación; las capturas nativas de prueba no los sustituyen.
