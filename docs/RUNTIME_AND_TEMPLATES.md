# Motor incluido y pruebas de plantillas

N4 y N5, entrega local **0.12.0, build 17**, 30 de noviembre de 2026. Se mantiene el flujo nativo, local y sin cuenta. Las clases y recursos editoriales originales se conservan. La implementación y su evidencia local no cierran la candidata 1.0 ni las verificaciones de distribución pendientes.

## Primer uso

El paquete para Apple Silicon incluye Tectonic 0.17.0. En Configuración → Composición, Naberius comprueba el ejecutable macOS arm64, su versión y el SHA-256 del manifiesto del paquete. «Detalles del motor» muestra su procedencia y huella. La ruta alternativa queda dentro de «Otro motor local (avanzado)»; se puede volver al motor incluido.

El motor y los recursos TeX son componentes distintos: el ejecutable está incluido; los paquetes y fuentes TeX se descargan mediante una acción explícita. Cuando faltan, «Preparar recursos…» explica que usará Internet. Prepara el documento y estructuras matemáticas habituales de su plantilla; después comprueba el PDF sin red. Una plantilla o glifo nuevo puede requerir otra preparación. Se puede seguir escribiendo y guardando mientras falten recursos.

En el paquete, la detección prioriza una ruta elegida y después el motor incluido. El desarrollo desde código conserva detección del sistema y del runtime disponible. Las comprobaciones costosas se realizan fuera del actor principal y tienen cancelación; no hay descargas ni comprobaciones periódicas al escribir.

La composición utiliza `--untrusted` y un perfil de archivos/procesos, también para documentos integrados. Los recursos se guardan en una caché local explícita. El motor se normaliza con `realpath` POSIX; el perfil admite las rutas lógica y física del mismo ejecutable y los alias `/tmp`/`/var` de los directorios de trabajo/caché, sin abrir otros archivos privados. El entorno del proceso es mínimo, con `PATH=/usr/bin:/bin`. La prueba sin conexión deniega red en el sistema operativo, además de usar `--only-cached`.

## Catálogo

Configuración → Plantillas muestra el documento principal, clase, motor requerido, sistema bibliográfico y recursos conservados. Si falta una clase, ofrece completar recursos o crear un diseño libre. LuaLaTeX/Biber mantienen su estado no admitido; conservar el ZIP no equivale a poder componerlo.

La procedencia de las imágenes es explícita:

- **Referencia incluida:** el PDF del ZIP correspondiente a su entrada principal, con su nombre de archivo. No es una prueba generada por Naberius.
- **Miniatura esquemática:** ilustración genérica cuando no existe esa referencia PDF.
- **PDF probado localmente:** documento sintético compuesto con la plantilla y el motor disponibles, con fecha, primera página, registro y acceso al PDF completo.

«Probar sin conexión» genera una prueba independiente con texto, ecuación, referencia cruzada y tabla. No sustituye el documento activo, su selección, plantilla ni historial de deshacer. «Preparar recursos y probar…» confirma expresamente la descarga y termina con una prueba sin red. «Comprobar estado» vuelve a verificar la caché vigente. Un PDF generado con diagnósticos indica cuántos avisos tiene y permite revisar el registro; generar el archivo no equivale a una prueba sin avisos.

La referencia y la prueba pueden tener contenidos distintos. No se comparan píxel por píxel ni se presenta el aspecto de una referencia como una certificación del documento del usuario.

## Caché y validez

Las pruebas se guardan fuera del `.nab`, en `TemplateProofs` dentro del soporte local de Naberius. La clave incluye el contenido completo de la plantilla/paquete, la huella del motor, la revisión del documento de prueba y un índice de rutas, tamaños y fechas de los archivos de la caché TeX. El PDF generado se verifica mediante SHA-256. La revisión actual del documento sintético es `naberius-template-proof-2`: usa Alfa/Beta en texto y griego en matemática, e invalida las pruebas de la revisión anterior. Una prueba con un PDF corrupto o clave anterior no se reutiliza.

La comprobación se hace al abrir/seleccionar la plantilla, cambiar la ruta del motor o pulsar «Comprobar estado». No se vigila continuamente el disco. Las modificaciones externas requieren esa nueva comprobación. El almacén conserva hasta 24 pruebas y 128 MiB; cada PDF se limita a 32 MiB.

Al cambiar de plantilla o cancelar, los resultados anteriores no se publican sobre la selección nueva. La corrección final vuelve a comprobar la identidad de la operación y su cancelación **después de la última suspensión**, tanto al cargar la caché como al generar una prueba. Dos casos deterministas retienen la resolución final del PDF, cambian de plantilla y comprueban que el resultado anterior no aparezca.

## Procedencia y distribución

Se incorpora el [ejecutable oficial de Tectonic 0.17.0](https://github.com/tectonic-typesetting/tectonic/releases/tag/tectonic%400.17.0), archivo `tectonic-0.17.0-aarch64-apple-darwin.tar.gz`. El pin reproducible está en [tectonic-release.json](../Resources/tectonic-release.json): SHA-256 del archivo `a3f1cac7c5678f01661a92212f58480ae3b0634115d880dbc59e2953ded45667` y del ejecutable original `b52b5a730e2b0b33087304f7720f649603953f270a6b1c88bb031e1ae01f7f9c`.

`python3 script/prepare_engine.py --download` descarga expresamente el archivo, comprueba huellas, tamaño y único miembro esperado, y conserva el ejecutable en `.vendor`, fuera de Git. El empaquetado usa esa copia verificada sin descargar nada. Firma el ejecutable anidado y registra su nueva huella en el manifiesto antes de firmar la app. En build 17, la huella posterior a firma es `f98b78d84f95d0a03a560451a3e2b7978106023637238668cbd35fb6d4f979aa`; difiere de la original porque la firma modifica el archivo.

Se conservan la licencia y los avisos de la fuente en `docs/licenses`; los paquetes TeX descargados conservan sus licencias propias. La [documentación oficial de caché](https://tectonic-typesetting.github.io/book/latest/getting-started/first-document.html) describe su preparación y reutilización. Naberius no instala MacTeX ni Homebrew.

La firma es ad hoc para la entrega local. Developer ID, notarización y una instalación física en otro Mac siguen pendientes. El ZIP verificado se identifica en [package-verification.json](runtime-catalog/package-verification.json); su verificación no equivale a haber instalado ese paquete.

## Evidencia y alcance

La batería completa cerrada tras la corrección de publicación, anterior al ajuste final del probe de revisión 2 y avisos, ejecutó **190 pruebas funcionales: 123 Core y 67 App**. Los informes de Swift Testing contabilizan 125 y 71 respectivamente, incluyendo 2 y 4 omisiones optativas. Contiene los dos casos de última suspensión, composición real, integridad del motor, invalidación de prueba y conservación del documento activo. El registro de esa ejecución es `/tmp/naberius-runtime/full-tests-reviewed-2.log`; [TESTING.md](TESTING.md) mantiene los resultados posteriores de caché vacía y el cierre del ajuste final del probe/avisos. Esta cifra no certifica la batería de ese último ajuste antes de su resultado.

El primer caso de caché vacía terminó con éxito: recursos ausentes → preparación explícita (**214,654 s**) → PDF con red denegada (**0,754 s**); caso completo **215,858 s** en el M1 de desarrollo. [clean-cache.json](runtime-catalog/clean-cache.json) y [clean-cache.pdf](runtime-catalog/clean-cache.pdf) conservan el resultado. Es una caché aislada en el Mac de desarrollo, no otro Mac ni una máquina virtual limpia. Estos artefactos del primer caso corresponden al probe de revisión 1 y conservan avisos de α/β en texto corriente. La revisión 2 corrige ese contenido y hace explícito el número de avisos; sus resultados posteriores se registran en TESTING. La generación del PDF no certifica toda cobertura de glifos.

Un clon del bundle se comprobó mediante el auxiliar de desarrollo [runtime_probe.swift](../script/runtime_probe.swift), con `PATH=/usr/bin:/bin` y sin `CODEX_TECTONIC_PATH`. Detectó el motor incluido (`bundled=true`), verificó su versión/huella y generó un PDF con red denegada. El auxiliar sustituye el ejecutable principal solo en la copia de prueba; no es un recorrido de la interfaz instalada. La alteración deliberada del manifiesto fue rechazada antes de componer; se restauró el original. Se conservan [metadatos](runtime-catalog/bundled-engine.json), [PDF](runtime-catalog/bundled-engine.pdf) y [resultado de integridad](runtime-catalog/integrity-test.txt). Registro de sesión: `/tmp/naberius-runtime/package-test-physical.log`; «physical» en ese nombre alude a la ruta de archivos, no a otro equipo físico.

Las cinco plantillas aportadas se revalidaron conservando sus originales: Springer, IEEE, JIMIS y MECS generaron PDF; CJS informó que falta `cjs-rcs-article.cls`, como su ZIP original. [editorial-results.json](runtime-catalog/editorial-results.json) registra cada resultado. Ninguno certifica compatibilidad con todos los documentos de una editorial.

Las **siete capturas** de [runtime-catalog](runtime-catalog/README.md) se generaron después de la corrección mediante `NSHostingView`, con vistas reales y datos de prueba. Se copiaron también a `.impeccable/review/runtime-catalog`. Su índice registra procedencia, estados y huellas. No son capturas de pantalla física ni verifican teclado o VoiceOver.

La revisión independiente de la corrección P2 emitió **ship** para la corrección P2 de publicación obsoleta, sus pruebas, las capturas y el código revisados. El dictamen se limita a ese alcance. La extensión conserva superficies semánticas y controles nativos, sin tokens nuevos. `DESIGN.md` (registro 0.2.0), `docs/BRAND.md` (0.3.0) y `.impeccable/design.json` permanecen históricos; esta entrega no convierte su antigüedad en una actualización normativa del sistema visual.

## Cierre de la entrega

0.12.0 build 17 está instalada en Aplicaciones, con la copia anterior en la Papelera. La batería final de191 funcionales regulares y la revalidación de cinco formatos pasaron; los cuatro PDF editoriales generados conservan avisos explícitos en su registro, y CJS conserva la clase ausente como fallo pendiente. El PDF final del motor incluido y su manifiesto están en `runtime-catalog`.

La revisión independiente aprobó la corrección de publicación obsoleta. El ajuste posterior de glifos/avisos tuvo revisión manual de sustitución por límite de uso del revisor, con PDF real, prueba de caché y diagnóstico. Detalles y límites en [la evidencia](runtime-catalog/README.md) y [TESTING.md](TESTING.md).
