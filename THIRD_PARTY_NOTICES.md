# Avisos de terceros

## citeproc-js

Frank Bennett, Copyright 2009–2019, con los avisos incluidos en el archivo distribuido. Fuente: https://github.com/Juris-M/citeproc-js . No modificado. Licencia dual CPAL 1.0 o AGPL 3.0 o posterior. Se incluyen los textos completos en docs/licenses/citeproc-AGPLv3.txt, citeproc-CPAL.txt y citeproc-LICENSE.txt. Naberius elige la opción **AGPL-3.0-or-later** para citeproc-js y para su código propio. Se conservan los avisos originales y ambos textos de la licencia dual por procedencia; la distribución de Naberius se realiza bajo la opción AGPL.

## Citation Style Language

Estilos APA, IEEE, Chicago y NLM citation-sequence (Vancouver), y locales es-ES/en-US: https://github.com/citation-style-language/styles y https://github.com/citation-style-language/locales . Conservan sus autores, enlaces y derechos dentro de los XML. Repositorios bajo CC BY-SA 3.0: https://creativecommons.org/licenses/by-sa/3.0/ . No se modificaron los XML; el fichero Vancouver conserva el identificador original nlm-citation-sequence. Se incluye únicamente con otro nombre de recurso local. Desde 0.6.0, Naberius genera en memoria extensiones de forma narrativa: una variante del macro author-short de APA con conjunción textual y un bloque intext para los estilos numéricos. Conservan esta procedencia y CC BY-SA 3.0; los XML originales distribuidos y sus atribuciones permanecen intactos.

## SyncTeX

Lector oficial SyncTeX 1.31 de Jérôme Laurens, copyright 2008–2024, licencia MIT. Revisión fija 04cf8e3e8665ff203248d7af78ee1129afbc1b64 de https://github.com/jlaurens/synctex . Los dos archivos C y cuatro headers originales se conservan sin modificar en Sources/CSyncTeX; el puente y la configuración local de Naberius evitan modificar el locale global del proceso. Se incluye el texto íntegro en docs/licenses/SyncTeX-MIT.txt y en la app. No se distribuye el ejecutable de línea de comandos; se utiliza zlib del sistema. Ver docs/SYNCTEX.md.

## Motor y frameworks

Desde 0.12.0 se redistribuye el ejecutable oficial arm64 de Tectonic como proceso separado, con sus avisos y procedencia descritos abajo. El usuario puede elegir otro ejecutable local. https://tectonic-typesetting.github.io/ . SwiftUI, AppKit, PDFKit, JavaScriptCore, CryptoKit y Compression pertenecen al SDK de Apple. Los SF Symbols se usan dentro de controles nativos; no se exportan como recursos independientes.

## Icono

Interpretación geométrica original del sello histórico de Naberius, consultado en The Goetia (Mathers/Crowley, 1904). La ficha histórica y los créditos están en docs/BRAND_AUDIT.md. No se redistribuye el escaneo ni el SVG de otra persona. Los PNG se generan desde script/make_brand.swift.

## Latin Modern

Latin Modern 2.005, B. Jackowski y J. M. Nowacki, en nombre de TeX Users Groups; derivada de Computer Modern de Donald E. Knuth. Procedencia: https://ctan.org/tex-archive/fonts/lm . Se distribuyen sin modificar los cuatro estilos lmroman10-{regular,bold,italic,bolditalic}.otf. Licencia GUST Font License, con README y manifiesto originales en Sources/NaberiusCore/Resources/Fonts/. Se copian también al proyecto LaTeX exportado. El registro de CoreText es exclusivo del proceso; no instala fuentes globales.

SwiftMath, commit dc079d84dfdc2f782a124c1506d025ed15967f4e: vista matemática rápida nativa. Copyright (c) 2023 Computer Inspirations, licencia MIT, conservada en docs/licenses/SwiftMath-MIT.txt. Sus fuentes y avisos se incluyen en SwiftMath_SwiftMath.bundle/mathFonts.bundle. La composición PDF de Naberius sigue a cargo de Tectonic. https://github.com/mgriebling/SwiftMath

## Tectonic 0.17.0 incluido

El paquete macOS incorpora el ejecutable oficial arm64 de Tectonic, distribuido como proceso separado. Procedencia, SHA-256 del archivo original y del binario en `Resources/tectonic-release.json`; descarga reproducible explícita mediante `script/prepare_engine.py --download`. Fuente y licencia originales: https://github.com/tectonic-typesetting/tectonic/tree/tectonic%400.17.0. Se conservan `docs/licenses/Tectonic-MIT.txt` y los archivos LICENSE del código fuente en `docs/licenses/Tectonic/`. Tectonic indica que componentes derivados tienen otras licencias; sus fuentes y avisos originales siguen disponibles en ese repositorio y en la versión enlazada. Los paquetes/fuentes TeX obtenidos durante la preparación se guardan en la caché del usuario, con sus licencias propias; no forman parte del binario de Naberius.
