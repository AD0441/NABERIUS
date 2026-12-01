# Matemática rápida y herramientas de inserción

Entrega local 0.10.0, 30 de noviembre de 2026. Primera implementación de N1 y N2 del estudio de editores LaTeX. Tectonic conserva la composición del PDF completo y la clase editorial real.

## Editar y comprobar

Haz doble clic en una ecuación del documento. La zona superior conserva su estructura seleccionable: elige una parte o navega con Tab y ⇧Tab. «Añadir estructura» y «Añadir término» mantienen las operaciones anteriores.

La zona inferior ofrece dos opciones:

- **Vista rápida:** SwiftMath representa la fórmula con Latin Modern mientras se modifica. Se actualiza tras una pausa de 80 ms; el análisis, dibujo y codificación se ejecutan en un actor serial fuera del actor principal. No ejecuta Tectonic ni consulta la red al escribir.
- **Prueba LaTeX:** «Componer con LaTeX» conserva la prueba matemática real mediante Tectonic, bajo demanda y con sus recursos disponibles. La composición del documento final continúa usando su plantilla.

La vista rápida orienta y no garantiza igualdad de fuentes o composición con todas las revistas. Si SwiftMath no admite una expresión, se ofrece la prueba LaTeX sin cambiar ni borrar los datos. Al modificar la fórmula, vuelve a seleccionarse Vista rápida. Una expresión ancha o alta puede desplazarse dentro de la vista. Desde 0.11.0, la [ayuda de ancho](EQUATION_WIDTH.md) ofrece distribuciones en líneas que se aplican expresamente.

La caché rápida conserva hasta 32 imágenes y 8 MiB de PNG codificado. Las imágenes se generan al doble de tamaño para presentación; se comprueban sus dimensiones y el área máxima de cuatro millones de píxeles antes de convertirlas a PNG y guardarlas en caché. No se confunde esa caché con la de pruebas LaTeX. Esos límites no son una medición del consumo total de la aplicación.

## Símbolos y fragmentos

«Símbolos y fragmentos…» abre un buscador por nombre, carácter o comando, por ejemplo `epsilon`, `∀`, `\forall` o `fraccion raiz`. Las categorías separan letras griegas, operadores, relaciones, conjuntos, flechas y fragmentos. Selecciona un resultado y pulsa «Insertar en parte activa». El botón tiene la acción predeterminada de Intro; el recorrido físico completo de teclado sigue pendiente de verificación.

El catálogo inicial contiene 68 símbolos y seis fragmentos: fracción con raíz, potencia de fracción, suma de fracciones, integral con raíz y matrices identidad 2 × 2 / 3 × 3.

- Un símbolo se añade al final del texto de la parte activa. Si se seleccionó una estructura completa, se conserva como primer término y el símbolo se añade como segundo.
- Los fragmentos incorporan la parte activa dentro de su estructura, conservando las demás partes de la ecuación.
- Las matrices identidad sustituyen la parte activa; se pueden deshacer como cualquier inserción.

La selección pasa a una hoja editable del fragmento insertado. Se mantienen UUID del objeto, cursor del documento y deshacer/rehacer. No se ejecuta código de fragmentos externos. Editar una ecuación heredada puede promover el archivo al esquema matemático 5 ya existente desde 0.8.0; esta entrega no crea un esquema nuevo.

La estrella añade o quita favoritos. Favoritos y los últimos 12 elementos únicos usados se guardan como preferencias locales, fuera del `.nab`. Los recientes se actualizan únicamente tras una inserción válida; no se envían a servicios externos.

## Dependencia y alcance

SwiftMath está fijado al commit `dc079d84dfdc2f782a124c1506d025ed15967f4e`. Su licencia MIT se conserva en `docs/licenses/SwiftMath-MIT.txt`; sus fuentes y avisos viajan en el recurso SwiftMath de la app. Se comprobó un renderizador aislado con red denegada y con el recurso original de compilación temporalmente oculto: las fuentes se cargaron desde el bundle copiado.

Esta vista rápida está integrada en el editor contextual de la ecuación. No sustituye toda la página de escritura ni añade un motor TeX autónomo para los documentos. N3 tiene una primera implementación local en 0.11.0. N5 —catálogo de plantillas— y N4 —instalación independiente del motor— continúan pendientes. Las herramientas de casos y LaTeX avanzado también conservan su alcance posterior.

Las capturas de `docs/math-tools` proceden de NSHostingView con documentos sintéticos. `proof-latex.png` muestra una prueba generada por Tectonic real. La revisión independiente aprobó render y código al alcance suministrado; no constituye certificación física de popovers, teclado, VoiceOver ni cumplimiento integral de P0. DESIGN.md se conserva como registro histórico; esta guía describe la ampliación actual.
