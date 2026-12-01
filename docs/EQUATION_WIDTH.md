# Ayuda para fórmulas anchas

N3, entrega local 0.11.0, 30 de noviembre de 2026. Amplía el editor de ecuaciones existente, con sus controles nativos y superficies semánticas. No cambia la marca ni el formato `.nab`.

## Uso

Haz doble clic en una ecuación. La vista rápida incluye una línea vertical que señala el ancho disponible y un aviso cuando la fórmula podría necesitar reducción. «Distribuir en líneas…» permite elegir entre dos y tres líneas, continuadas o alineadas, cuando existen puntos de separación seguros. Revisa la vista previa y pulsa «Aplicar»; «Cancelar» conserva el original. Puedes deshacer y rehacer el cambio en una sola operación.

Las fórmulas en línea ofrecen «Pasar a bloque» antes de distribuirlas. Esta acción también es explícita y reversible; conserva la expresión y la opción de numeración ya almacenada. Una fórmula en bloque puede ocupar varias líneas con un único número y las mismas referencias.

La selección pasa a una parte editable de la primera línea. El objeto mantiene su UUID y el documento conserva cursor, referencias y bloques. Se reutiliza la estructura de líneas alineadas del esquema 5, sin migración nueva. Una fórmula heredada se promueve al esquema matemático existente al editarla.

## Estimación y medida

Sin un PDF actualizado, la vista usa Latin Modern a tamaño fijo y estima el ancho a partir del papel, márgenes, separación y cantidad de columnas, tamaño base y espacio orientativo para la etiqueta. Su texto dice «orientativo». Las clases importadas pueden definir fuentes y geometría diferentes.

Al componer el documento, Tectonic registra por UUID el ancho natural y el disponible usados por `NaberiusFitMath`, antes de su ajuste proporcional. El editor muestra esa medida únicamente para el documento y versión del PDF actuales. Cualquier edición, cambio de plantilla o documento invalida la medida. Si no se obtiene el registro, se conserva la estimación. La prueba individual «Componer con LaTeX» no aporta geometría editorial; el **PDF completo** verifica fuente, ancho y resultado final.

El porcentaje indica el tamaño conservado, no la cantidad que se resta: «al 59 %» significa que se reduce al 59 % del tamaño natural. La línea de la vista rápida es una guía; no recorta el contenido ni reproduce el PDF píxel por píxel. Las propuestas tienen su propia estimación y requieren una nueva composición para comprobarlas con la clase real.

## Conservación del contenido

El planificador separa únicamente signos binarios `+` / `-` o relaciones `=`, `≤`, `≥`, `≈`, `≡` de nivel superior. Conserva el orden de caracteres y todos los términos estructurados. No divide fracciones, raíces, potencias, operadores con límites, matrices ni grupos entre paréntesis/corchetes/llaves. Conserva signos unarios y exponentes científicos como `1e-3`.

No propone cambios sobre una estructura ya alineada ni cuando solo existe una relación entre dos términos. Rechaza agrupaciones incompletas, barras de valor absoluto u otras entradas ambiguas, saltos de línea, código con barras invertidas y más de 64 separaciones candidatas. En esos casos indica la edición manual mediante «Líneas alineadas».

La comprobación de contenido compara caracteres y subárboles íntegros, ignorando solo espacios ASCII de presentación. No evalúa ni simplifica matemáticas. Antes de aplicar comprueba identidad del documento, versión, fórmula original y conservación de contenido. Si el documento cambia mientras están abiertas las opciones, «Aplicar» se deshabilita y es necesario reabrirlas.

## Correspondencia con el sistema visual

La ampliación conserva el escritorio académico nativo descrito en [DESIGN.md](../DESIGN.md) y [BRAND.md](BRAND.md). `EquationPreviewSection` y `EquationLineOptions` reutilizan controles SwiftUI, SF Symbols y estilos de texto `.headline`, `.caption` y `.secondary`; el editor contextual sigue alojado por AppKit. `QuickMathPreview` mantiene `textBackgroundColor`, contenido con `.primary`, radio de 8 pt e inset de 12 pt. La guía usa `.secondary` al 45 % y 1 pt de grosor; el aviso de reducción añade el símbolo de advertencia y naranja de sistema, sin convertirlo en acento de marca. La fórmula permanece desplazable cuando supera la guía.

«Aplicar» y «Cancelar» conservan las acciones nativas predeterminada y de cancelación. El panel de opciones mide 520 pt y usa 18 pt de inset; el editor conserva sus 570 × 590 pt y controles compactos. Estas medidas describen las superficies observadas, no crean una escala global nueva. Se mantienen el acento adaptativo, el sello, la autoría y el destino Ko-fi de la familia.

Los registros de diseño siguen identificando su base histórica 0.2.0 y la actualización de marca 0.3.0; el catálogo `.impeccable/design.json`, fechado el 30 de octubre, conserva además el dibujo anterior del sello en su muestra HTML. Su descripción de ecuaciones precede a la vista rápida de 0.10.0. Esa deriva documental no se convierte en regla nueva ni se corrige como parte de N3: el código nativo y el alcance de esta entrega prevalecen. Se preservan esos archivos para una conciliación específica posterior.

## Límites y evidencia

La agrupación inicial equilibra longitud de términos, no resuelve un problema general de tipografía. Un término indivisible muy ancho puede seguir requiriendo reducción; el aviso permanece visible. No cambia automáticamente el tamaño de fuente, cantidad de columnas ni clase editorial. No detecta desbordes verticales de matrices altas.

Se probaron Tectonic sin red, una y dos columnas, numeración, referencias y una plantilla ZIP de dos columnas conservando su configuración. Una fórmula sintética pasó de 320,80669 pt a 115,56438 pt en tres líneas: con 189,9923 pt disponibles pasó del 59,22 % al 100 % del tamaño natural. En la clase importada, con 183,94 pt disponibles, pasó del 57,34 % al 100 %. Son resultados del documento de prueba, no garantías para cualquier revista.

[El inventario de evidencia](equation-width/README.md) registra nueve renders NSHostingView, seis PDF de antes/después, tres medidas JSON y cuatro páginas rasterizadas con Poppler. Las trece imágenes PNG tienen copias idénticas en `.impeccable/review/equation-width/`. Las capturas son fixtures de desarrollo de las vistas reales: claro/oscuro, propuestas, propuesta aún ancha, estado anterior, sin separaciones seguras, fórmula en línea y medida del PDF actual. No certifican apertura física de popovers, recorrido de teclado o VoiceOver. El control físico de pantalla sigue indisponible por el error de raíz enlazada documentado en TESTING.md; no se volvió a pedir desbloquear el Mac.

La revisión independiente emitió `ship` para esta ampliación a partir del código y las trece imágenes, sin correcciones materiales pendientes. No ejecutó pruebas ni certificó teclado o VoiceOver. La batería registrada por separado pasó 119 pruebas Core y 64 App ejecutadas (183 funcionales); el informe App enumera 67 porque incluye tres capturas optativas omitidas. El fixture de captura N3 se ejecutó aparte y pasó. Los registros están en `test-results-0.11.0.txt` y [TESTING.md](TESTING.md). El cierre registrado en TESTING confirma la instalación local en `/Applications/Naberius.app`, versión 0.11.0 build 16, con firma ad hoc estricta y binario idéntico al paquete; la copia 0.10.0 anterior se movió a la Papelera.

No se añade dependencia, IA, red automática ni composición por pulsación. La vista rápida mantiene el renderizador serial y la caché acotada de 0.10.0. El planificador se ejecuta al abrir las opciones. La composición completa sigue siendo explícita o la previsualización automática ya configurable del documento.
