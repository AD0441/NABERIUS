# Formato .nab v1

Un .nab es un único archivo binario autocontenido, no una carpeta ni una dependencia de la biblioteca personal.

| Campo | Representación |
| --- | --- |
| Cabecera | UTF-8 `NABERIUS\0` + `1\n` (11 bytes) |
| Tamaño del JSON | UInt64 big-endian (8 bytes) |
| Integridad | SHA-256 del JSON sin comprimir (32 bytes) |
| Contenido | JSON UTF-8 comprimido con LZFSE de Apple |

El JSON tiene `schemaVersion=1`, UUID del documento, metadatos, copia efectiva de plantilla, bloques, nodos académicos, assets con Data base64, referencias, cursor UTF-16 y fecha de modificación. Los bloques contienen UUID, estilo y marcas de texto (negrita, cursiva, super/subíndice, enlace o UUID de objeto). Las imágenes tienen nombre informativo y UUID: no dependen de rutas externas. TIFF conserva el original junto a una representación PNG de trabajo.

Se rechazan versiones desconocidas, checksum incorrecto, identificadores duplicados, referencias a recursos ausentes y dimensiones inseguras. Límites: 128 MB de JSON descomprimido, 32 MB por imagen/representación y 80 MB de recursos combinados. No se extraen rutas arbitrarias del archivo. El checksum detecta corrupción; no es firma de autenticidad.

El guardado usa Data.write(.atomic) y comprueba la huella del archivo leído antes de sobrescribir. Un cambio externo produce un conflicto y ofrece guardar copia. La protección no sustituye la coordinación entre herramientas externas que escriban simultáneamente sin respetar bloqueos.

## Recuperación

`~/Library/Application Support/Naberius/Recovery/<UUID>.nab` es el snapshot. `<UUID>.nab.journal` contiene transacciones JSON por línea, con bloques modificados, orden y propiedades cambiadas. Cada transacción se sincroniza a disco desde el actor de almacenamiento. Los checkpoints sustituyen el snapshot atómicamente y consolidan el diario. Al recuperar se reproducen solo líneas completas; una última transacción truncada se descarta. No se promete recuperar bytes que todavía no llegaron al sistema de archivos.

## Intercambio

El proyecto LaTeX exportado incluye main.tex, references.bib, references.json y assets/. Las cuatro fuentes Latin Modern y su licencia se incluyen en fonts/. Los motores y las familias de sistema opcionales no se incluyen. Abrir en otro Mac conserva los datos, pero reproducir el PDF exige un motor y las fuentes declaradas. El esquema está en Sources/NaberiusCore/Document.swift; la implementación del contenedor en Archive.swift.

## Extensiones compatibles de 0.2.0

La plantilla admite layout y lockedProperties opcionales; los archivos antiguos sin esos campos siguen siendo legibles. layout registra clase LaTeX, sangría, espacio entre párrafos, encabezado/pie, numeración de página y correspondencia. El estilo appendix y el nodo separator son semánticos. Las versiones antiguas de la aplicación no conocen esos valores y deben actualizarse antes de abrir documentos que los usen.

El portapapeles propio utiliza un contenedor .nab con la selección y solo sus objetos, imágenes y referencias necesarios. Al pegar se clonan UUID y se reconectan destinos internos; los recursos idénticos se reutilizan. Un destino no copiado entre documentos se marca como ausente. No se incluyen rutas de imágenes ni una dependencia de la biblioteca personal.


## Schema 3

Columnas, separación y márgenes por lado son opcionales en `DocumentLayout`. Los documentos que los usan se guardan como schemaVersion 3; los demás conservan 1 o 2 según sus recursos. Se validan una o dos columnas, separación de 3 a 20 mm y márgenes finitos de 10 a 60 mm. Versiones anteriores rechazan schema 3 para evitar descartar estos ajustes.

## Schema 4 — listas automáticas (0.6.0)

Los nodos `figureList` y `tableList` conservan su UUID y posición en los bloques. Su contenido se deriva de los elementos del documento; los números de página se calculan al componer. Un documento que los incluye se guarda con `schemaVersion=4`, también al copiar un fragmento o recuperar un diario iniciado con una versión anterior del esquema. Las versiones anteriores de Naberius deben actualizarse para abrirlo. Sin esos nodos se conserva el esquema mínimo anterior, o una versión superior que ya tuviera el archivo. El contenedor binario sigue siendo v1.

## Schema 5 — ecuaciones estructuradas (0.8.0)

`MathExpression.structure` almacena un árbol opcional de términos con `kind`, `text`, `children`, `rows` y `columns`. Las fórmulas planas de documentos anteriores se abren con sus campos originales y se convierten a un árbol para editarlas. Solo las fórmulas con estructura almacenada requieren schema 5. Se conserva el UUID de la ecuación y las referencias que apuntan a él.

La validación limita la profundidad a 16, los términos a 1024 y las matrices a 10 × 10. También verifica las dimensiones y la unicidad de los identificadores de fila y columna de cada tabla. Los fragmentos y el diario conservan las estructuras. Naberius 0.8.0 puede abrir los esquemas anteriores. Abrir schema 5 requiere 0.8.0 o posterior. El contenedor binario sigue siendo v1.

## Schema 6 — notas de revisión (0.13.0)

`reviewNotes` es opcional; los documentos antiguos sin este campo siguen siendo legibles. Cada nota conserva UUID, tipo de ancla (`block`/`node`), UUID de destino, texto, estado resuelto y fecha. Se admiten hasta 2000 notas de 8000 caracteres, con identificadores únicos. Una nota cuyo destino se eliminó se conserva para no perder el comentario. El diario admite altas, cambios y eliminación completa de notas.

Un archivo con notas promueve el esquema a 6; no se degrada automáticamente si después se eliminan. El contenedor binario conserva v1. El historial explícito se guarda fuera del archivo, en `History/<UUID>`, con instantáneas .nab comprimidas dentro de un envoltorio con metadata y huella. No anida el historial ni altera las referencias al abrir una copia.
