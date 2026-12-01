# Revisar documento

«Revisar documento» está en la barra lateral y en el menú Documento. Abre un panel bajo el editor, disponible en Escritura, Editor + PDF y PDF. El panel puede cerrarse para recuperar espacio. Concentración lo oculta.

## Comprobar y corregir

«Volver a revisar» ejecuta comprobaciones locales sobre una copia del documento fuera del actor principal. La aplicación no vuelve a analizarlas por cada tecla. Seleccionar un aviso muestra su explicación y, cuando existe una ubicación comprobada, la acción para localizarlo. El panel permanece abierto al corregir.

Se comprueban objetos ausentes, referencias cruzadas cuyo destino ya no existe, citas sin sus referencias e imágenes sin recurso. Los avisos de objetos existentes llevan al rango exacto del adjunto y abren sus propiedades. Si el objeto ya no existe, el aviso lleva al párrafo que lo contiene. Los demás avisos de párrafo llevan al bloque. Una ecuación en línea, sin etiqueta de numeración, no se ofrece como destino de referencia cruzada.

Los registros bibliográficos se revisan según el tipo de fuente: título, publicación contenedora para artículos/capítulos/ponencias, editorial o institución para libros/capítulos/informes/tesis y URL para páginas web. Son avisos para comprobar, no rechazo de fuentes válidas. No se exige DOI, autor personal ni año a obras que pueden carecer legítimamente de ellos. El formulario conserva vacíos los datos que no se conocen.

Los posibles duplicados se detectan por DOI normalizado o por coincidencia de título, autores y año. El título solo no basta. Se conservan ambos registros y el usuario decide qué corregir. Los avisos conservados de una importación se identifican expresamente como información de la importación original, sin presentarlos como una nueva pérdida de datos. «Editar referencia…» abre el mismo formulario de la biblioteca y vuelve a revisar al guardar.

## Composición LaTeX

«Actualizar PDF» ejecuta la composición local existente. La sección Última composición interpreta desbordes, referencias/citas sin resolver, glifos y recursos ausentes y errores de TeX reconocidos. Conserva también el registro para los avisos que no entiende.

El motor asocia los nombres de archivos generados con UUID de bloques. Se extraen los diagnósticos del registro completo antes de acotarlo y de limpiar temporales, incluso cuando la composición falla. Solo una ubicación explícita que coincida con ese mapa permite navegar al editor. Una línea de `main.tex`, una clase editorial o un archivo no identificado no se convierte en un párrafo aproximado. El número de línea original se conserva en el extracto del registro; la navegación editable llega al bloque, no a un carácter TeX inventado.

Cada grupo muestra la versión de edición de la sesión a la que corresponde. Después de editar o deshacer se marca como anterior y se retira la acción de navegación hasta comprobar de nuevo. Una composición que termina después de una edición conserva la versión de su copia original. Cambiar de documento descarta la revisión anterior. Un fallo no reemplaza el último PDF válido.

## Alcance

Todo el análisis es local y no necesita cuenta, IA ni consultas de DOI. La revisión no corrige datos por sí sola, no fusiona referencias y no instala dependencias. «Preparar recursos…» conserva el flujo explícito existente que explica el uso de Internet antes de descargar fuentes o paquetes.

El analizador reconoce patrones de Tectonic/LaTeX, no todos los mensajes posibles de cualquier clase. Los avisos sin ubicación explícita mantienen explicación y registro. No hay diagnóstico carácter por carácter ni análisis semántico del contenido académico. Colecciones, etiquetas y filtros bibliográficos avanzados siguen fuera de este lote.

La evidencia nativa de prueba y sus límites se describen en [TESTING.md](TESTING.md). Las capturas programáticas con un documento sintético permiten revisar la distribución del panel; no sustituyen el recorrido de ratón/teclado en una sesión de pantalla.

Desde 0.9.1 se agrupan los avisos multilínea de paquetes y el contexto de errores. Los avisos de fuentes y espaciado se reconocen como advertencias, y los fallos fatales conservan su nivel de error. Se diferencian archivos distintos aunque emitan el mismo mensaje. Un tiempo agotado conserva el registro parcial y tiene su propia explicación; una cancelación explícita no se presenta como ese fallo. La inspiración y sus límites están en [OVERLEAF_REVIEW.md](research/OVERLEAF_REVIEW.md).
