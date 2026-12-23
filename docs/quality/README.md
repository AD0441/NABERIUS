# Revisión de calidad del código

Revisión aplicada con `code-review-and-quality` sobre el código 0.13.0 (`09b21fe`). La copia de trabajo principal tenía únicamente la limpieza documental autorizada; se conservó. La base, los cambios y las pruebas se trabajaron en un checkout aislado limpio, con cambios separados en commits. El último ref de código revisado es `51117549fa7beaab0fca01dccb2a416ad0e9c0e2`.

## Correcciones y simplificación

Los siguientes defectos existían en la base:

- **Correctitud:** las ecuaciones en línea con `numbered=true` consumían un ordinal que LaTeX no dibuja. Se excluyen del contador semántico. Autores como `,` o `,,` podían acceder a una lista vacía y cerrar la composición/exportación; se conservan como literales CSL, sin inventar metadatos.
- **Identidad:** aplicar un estilo convertía de nuevo todo el texto a bloques y reemplazaba el UUID de un párrafo vacío final. Ahora se actualizan los bloques canónicos seleccionados mediante `nab.block`; notas, contenido multilínea, vecinos y deshacer conservan sus identidades.
- **Recuperación:** Inicio seguido de Salir podía omitir escrituras pendientes. Una sola cola conserva las transacciones y consolidaciones, mantiene snapshots fallidos y permite reintentar después de reparar el almacenamiento. Los errores de persistencia se propagan antes de autorizar el cierre.
- **Orquestación:** crear, abrir y restaurar instalan el documento mediante el mismo flujo. Restaurar una versión ya no crea primero un borrador vacío de recuperación. Cancelar o sustituir el cálculo de citas deja de producir una alerta; los resultados y errores se limitan a su solicitud vigente.
- **Cancelación:** ZIP comprueba cancelación tras verificar y leer el archivo antes de reemplazar el destino. Markdown rechaza o limpia una exportación cancelada. Las pruebas preservan un destino existente.

Se eliminaron `showLibrary`, `diskTask`, el logger de recuperación reemplazado por la cola común, un parámetro `dark` sin uso y una rama vacía. No se agregaron dependencias ni cambió el formato del documento.

La revisión independiente encontró dos errores en una primera implementación —selección por saltos de línea y reintento de un error ya completado—. Ambos se corrigieron y tienen regresión; el pase final los puntuó resueltos. Las revisiones independientes de Core y de estos cambios no dejaron observaciones requeridas abiertas.

## Arquitectura, seguridad y rendimiento

`DocumentIndex` es una vista derivada e inmutable de una revisión del documento: identifica nodos, recursos, títulos, orden y números. Se construye una vez por pasada en el editor, LaTeX, Markdown y el selector de referencias. No se guarda en `.nab` ni introduce una caché que deba invalidarse. Conserva colocaciones repetidas, el primer ordinal y destinos ausentes explícitos.

Se revisaron los límites de entrada afectados y los consumidores de cada cambio. Se mantienen validación del archivo, identidades, rutas relativas, aislamiento del motor, descargas expresas, versiones fijadas y licencias existentes. No se modificaron las bibliotecas de terceros ni se afirma una auditoría externa de vulnerabilidades.

Medición local con Apple M1, 8 GB, Core compilado en `release`, tres muestras por caso; se compara la mediana de generación del código LaTeX, sin composición PDF ni red:

| Objetos | Antes | Después | Relación |
| --- | ---: | ---: | ---: |
| 100 | 9,873 ms | 3,148 ms | 3,14× |
| 300 | 88,218 ms | 6,970 ms | 12,66× |
| 600 | 483,096 ms | 10,040 ms | 48,12× |

Los tres casos produjeron exactamente el mismo número de bytes y SHA-256 antes/después. Es evidencia de esa carga sintética; no mide toda la app, latencia de escritura, batería ni memoria. [Comparación](render-comparison.json), [muestras previas](render-before.jsonl), [posteriores](render-after.jsonl) y [auxiliar reproducible](render-benchmark.swift). El auxiliar requiere enlazar el Core y CSyncTeX del build y colocar su bundle de recursos al lado del ejecutable, usando el mismo SDK de Xcode.

## Verificación

Base: 206 pruebas funcionales ejecutadas. Cierre: **221 ejecutadas y aprobadas**, 143 Core y 78 App; ocho pruebas optativas de caché vacía, catálogo externo y capturas se omitieron. Incluye composición Tectonic/SyncTeX real, archivo, recuperación, exportaciones y comportamiento AppKit. El catálogo español verificó 1058 claves. El paquete optimizado compiló y verificó su firma ad hoc estricta usando el motor local fijado, sin descargar otro motor.

Se invirtió deliberadamente `!node.inline` en el índice y se ejecutó la regresión de numeración: falló como debía. Después se restauró el archivo y pasó la batería completa. [Registro de mutación](mutation.json) y [verificación estructurada](verification.json).

Los logs completos y el checkout de prueba fueron temporales. Esta carpeta conserva la evidencia compacta actual; ese paquete de comprobación no se instaló ni publicó; en ese momento la app instalada y la descarga pública eran 0.13.0. La entrega 0.13.1 se empaquetó y verificó por separado: [identidad e instalación](../releases/0.13.1.json) y [registro de entrega](../TESTING.md#0131--23-de-diciembre-de-2026). No hubo cambios de apariencia ni certificación nueva de interacción física.

La terminación inmediata de los procesos auxiliares de ZIP sigue siendo una mejora opcional: la espera se ejecuta fuera del actor principal y los tamaños están limitados, pero el proceso ya iniciado termina antes de comprobar la cancelación. Se conserva como trabajo posterior, responsable de seguimiento: Codex.
