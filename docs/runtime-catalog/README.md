# Evidencia del motor y catálogo — 0.12.0, build 17

Registro local del 30 de noviembre de 2026. El alcance de la entrega está en [RUNTIME_AND_TEMPLATES.md](../RUNTIME_AND_TEMPLATES.md); el estado general y las ejecuciones se mantienen en [STATUS.md](../STATUS.md) y [TESTING.md](../TESTING.md).

## Procedencia de las siete capturas

Generadas después de corregir la publicación de una prueba anterior al cambiar de plantilla. [RuntimeCatalogEvidenceTests.swift](../../Tests/NaberiusAppTests/RuntimeCatalogEvidenceTests.swift) monta las vistas reales de SwiftUI en `NSHostingView`, con estado y documentos sintéticos, y las rasteriza mediante el capturador de desarrollo. `proof-light` y `proof-dark` usan Aqua/Dark Aqua. El catálogo usa las plantillas aportadas; las pruebas PDF se componen realmente con Tectonic.

La salida original de esta revisión se guardó en `/tmp/naberius-runtime/probe2-evidence`; los siete PNG se copiaron aquí y a `.impeccable/review/runtime-catalog`. Se verificó igualdad de bytes entre las tres ubicaciones. El registro de generación es `/tmp/naberius-runtime/final-0120-tests.log`. Los tamaños siguientes son los del PNG, no medidas nuevas del sistema visual.

| Archivo | Estado mostrado | PNG (píxeles) |
| --- | --- | --- |
| [composition.png](composition.png) | Configuración de composición y detalles del motor | 1460 × 1120 |
| [catalog-reference.png](catalog-reference.png) | Catálogo con referencia PDF editorial incluida | 1460 × 1200 |
| [proof-light.png](proof-light.png) | Prueba generada localmente, apariencia clara | 980 × 1100 |
| [proof-dark.png](proof-dark.png) | Prueba generada localmente, apariencia oscura | 980 × 1100 |
| [proof-empty.png](proof-empty.png) | Plantilla sin prueba local guardada | 980 × 460 |
| [proof-missing-class.png](proof-missing-class.png) | Clase CJS ausente y acciones para completar recursos | 980 × 720 |
| [preview-origins.png](preview-origins.png) | Diferencia entre referencia incluida y miniatura esquemática | 1080 × 460 |

No son fotografías de pantalla ni una sesión de clics. No acreditan teclado, VoiceOver, foco de una ventana instalada ni todos los estados de PDFKit. Las referencias del ZIP y las pruebas sintéticas pueden mostrar contenido diferente: su apariencia no se compara píxel por píxel. No se extrajeron colores ni tokens nuevos de estos PNG. DESIGN 0.2.0, BRAND 0.3.0 y el sidecar de diseño conservan su condición de registros históricos.

La revisión independiente de la corrección P2 emitió `ship` limitado a la corrección P2 de publicación obsoleta, los casos deterministas, las capturas y código revisados. [TemplateProofStateTests.swift](../../Tests/NaberiusAppTests/TemplateProofStateTests.swift) fuerza la última suspensión de resolución del PDF en carga y generación, cambia de plantilla antes de liberarla y comprueba que no se publica la prueba anterior. El dictamen no certifica instalación en otro Mac ni el conjunto de requisitos P0.

SHA-256 de las capturas conservadas:

```text
dc2de850fe985adacc5d7ee431f52e1aec7c331c8d11e2d08bd500ac7db67850  catalog-reference.png
96f67bf65360faaed0f9a7aea4ad96e7e17e45dfe23316ff73552eb24999febe  composition.png
f3b5bc58faa9441611e71064ae2948abbd523f5d05845c1580e62adaa233b8bb  preview-origins.png
8ca4686a58e57a75f58cdb69534229b9d1c8d251cbfd0980145fcde0bca66393  proof-dark.png
ba623771269ee7a34c92ae235d0e70594e9523d636e429eecb3266c1a0f16d9b  proof-empty.png
2957c800d941537f40b3ef3f57fcefb113ae331eaf0c60da687bb55845ea40ac  proof-light.png
b1462262d1b0c5cf292fe66edb169aca8e07319bf7df30f77f93d75833381309  proof-missing-class.png
```

## Evidencia de ejecución y paquete

| Archivo | Qué demuestra | Límite |
| --- | --- | --- |
| [package-verification.json](package-verification.json) | Identidad de 0.12.0/build 17, SHA del ZIP y del motor firmado 0.17.0; dependencias observadas de sistema | Paquete local con firma ad hoc; su verificación no prueba instalación |
| [bundled-engine.json](bundled-engine.json), [bundled-engine.pdf](bundled-engine.pdf) | `bundled=true`, versión y SHA; PDF real con red denegada desde el motor incluido | Ejecutado mediante auxiliar de desarrollo en una copia del bundle en este Mac |
| [integrity-test.txt](integrity-test.txt) | Manifiesto alterado rechazado antes de componer; original restaurado | Caso negativo intencional; el error registrado es el resultado esperado |
| [clean-cache.json](clean-cache.json), [clean-cache.pdf](clean-cache.pdf) | Caché vacía: `needsResources` → preparación expresa → `ready` sin red | Primer caso, probe de revisión 1, en el Mac de desarrollo; conserva avisos α/β en texto corriente |
| [editorial-results.json](editorial-results.json) | Springer, IEEE, JIMIS y MECS con PDF; CJS con clase ausente | Resultado por paquete y documento sintético, sin garantía editorial general |

El auxiliar [runtime_probe.swift](../../script/runtime_probe.swift) sustituye el ejecutable principal solo en una copia de prueba. Se ejecutó sin `CODEX_TECTONIC_PATH`, con `PATH=/usr/bin:/bin` y recursos TeX ya preparados; la composición denegó red mediante el perfil del sistema operativo. La ruta absoluta del JSON identifica ese clon de sesión y puede dejar de existir. Registros de sesión: `/tmp/naberius-runtime/package-test-physical.log` e `/tmp/naberius-runtime/integrity-test.txt`. «physical» en el nombre del registro se refiere a normalización de ruta, no a otro Mac físico.

El primer caso limpio completo está en `/tmp/naberius-runtime/clean-tests-physical.log`: preparación **214,654 s**, composición posterior sin red **0,754 s**, caso **215,858 s**. El ejecutable viene en la app; sus recursos TeX siguen requiriendo descarga explícita. Esta evidencia no promete primera composición íntegramente sin conexión desde una caché vacía ni cobertura de todo glifo.

La batería completa cerrada tras corregir la publicación, anterior al ajuste final del probe de revisión 2 y avisos, está en `/tmp/naberius-runtime/full-tests-reviewed-2.log`: **123 Core + 67 App = 190 pruebas funcionales ejecutadas**. Los informes 125/71 incluyen 2/4 omisiones optativas. La repetición con caché vacía usa `/tmp/naberius-runtime/final-release-tests.log`. La revisión actual `naberius-template-proof-2` usa Alfa/Beta en texto y griego en matemática, invalida la caché anterior e indica el número de avisos cuando el PDF se genera con diagnósticos. Los resultados posteriores y el cierre de ese ajuste deben consultarse en [TESTING.md](../TESTING.md), sin deducir un éxito de una salida parcial.

El SHA-256 del ZIP verificado es `2b471e8269b97ab0c010a3516b48b69940ab6bb0f343f24acc5a8b3c6b71daff`. El motor firmado tiene SHA-256 `f98b78d84f95d0a03a560451a3e2b7978106023637238668cbd35fb6d4f979aa`; el pin del archivo oficial anterior a firma está en [tectonic-release.json](../../Resources/tectonic-release.json). Los metadatos del paquete distinguen ambas huellas.

Quedan pendientes una instalación física en otro Mac, el recorrido físico de catálogo/configuración y teclado, Developer ID y notarización. Los archivos temporales de sesión no son artefactos duraderos; los JSON, PDF y PNG de esta carpeta conservan el subconjunto de evidencia incorporado al proyecto. No se declara completa la versión 1.0.

## Cierre final del probe2

La batería final pasó 191 pruebas funcionales regulares. La ejecución con fixture editorial y captura activados enumera126 Core y 71 App:125 y68 ejecutadas, con1 y3 omisiones. De las193 ejecutadas, una es revalidación editorial y una es captura de desarrollo; no se suman ambas como pruebas funcionales regulares. El ensayo adicional de caché vacía también pasó en su ejecución separada.

El ajuste final de glifos/avisos se verificó manualmente porque el revisor independiente agotó su cuota. [Veredicto y alcance de sustitución](verdict-probe2-manual.md). El ship independiente anterior corresponde a la carrera de publicación y sus capturas; no se extiende retrospectivamente al ajuste nuevo. Las siete imágenes actuales corresponden al probe2. `bundled-engine-page.png` es una rasterización adicional del PDF final, no una captura física.

Instalada una sola copia activa en `/Applications/Naberius.app`, 0.12.0 build 17; la0.11.0 anterior se movió a la Papelera. Firma estricta y bytes de app, motor y manifiesto coinciden con el paquete verificado. SHA-256 ZIP final: `bfbda12e0b18113969b7e4d49bf3923b91aa081087b7224bbe333ca2f45dee7e`.
