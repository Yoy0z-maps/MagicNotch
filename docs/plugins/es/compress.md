<p align="center"><a href="../en/compress.md">English</a> · <a href="../ko/compress.md">한국어</a> · <a href="../ja/compress.md">日本語</a> · <a href="../zh-Hans/compress.md">简体中文</a> · <a href="../zh-Hant/compress.md">繁體中文</a> · <b>Español</b> · <a href="../fr/compress.md">Français</a> · <a href="../de/compress.md">Deutsch</a> · <a href="../pt-BR/compress.md">Português</a> · <a href="../ru/compress.md">Русский</a></p>

# Comprimir

**Zip que se abren bien en Windows, y zip de Windows sin nombres ilegibles.**

> Instálalo con clic derecho en el icono de la barra de menús → **Tienda de plugins…** → **Comprimir** → **Instalar extensión**.

Arregla los zip de tu Mac que se ven mal en Windows y los zip de Windows cuyos nombres se rompen en tu Mac.

- **Zip compatibles con Windows:** nombres en UTF-8 y normalizados (NFC), se sustituyen los caracteres que Windows no admite y se omiten .DS_Store, __MACOSX y los archivos ._
- **Extracción limpia:** detecta y extrae bien los zip creados en Windows con nombres en coreano, japonés o chino
- **Repara nombres rotos:** devuelve a su forma original los nombres que Utilidad de Archivo dejó como "∫∏∞Ìº≠"
- **Muchos formatos:** también extrae 7z, rar, tar, gz, bz2, xz, iso, cab, lzh y zip con contraseña
- Suelta archivos en la ventana de compresión, haz clic derecho en la bandeja o elige **Abrir con → Magic Notch** en Finder
- No necesita permisos

## Capturas de pantalla

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/1-window.jpg" alt="Suelta archivos para comprimir o extraer"><br>
  <sub>Suelta archivos para comprimir o extraer</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/2-names.jpg" alt="Nombres ilegibles de zip de Windows, corregidos"><br>
  <sub>Nombres ilegibles de zip de Windows, corregidos</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/3-settings.jpg" alt="Codificación, archivos de Mac y ubicación"><br>
  <sub>Codificación, archivos de Mac y ubicación</sub>
</p>

## Cómo se usa

1. Haz clic derecho en el icono de la barra de menús → **Comprimir** → **Abrir ventana de compresión**.
2. Suelta archivos o carpetas en **Comprimir** para crear un zip compatible con Windows, o en **Extraer** para descomprimir. Suelta los archivos con nombres rotos en **Corregir nombres ilegibles**.
3. También puedes hacer clic derecho en un archivo de la bandeja de archivos, o hacer clic derecho en un archivo comprimido en el Finder → **Abrir con** → **Magic Notch**.

## Atajos

| Atajo | Acción |
|---|---|
| `—` | Abrir ventana de compresión |

`—` significa que al principio no hay atajo. Asígnalos, cámbialos o desactívalos en **Ajustes → Atajos de teclado**, donde también se avisa si alguno coincide con una función rápida de macOS.

## Ajustes

Ábrelos en **Ajustes → Comprimir**. Abajo están los valores por omisión.

| Ajuste | Por omisión |
|---|---|
| Comprimir › Codificación de nombres de archivo | UTF-8 (recomendado) |
| Comprimir › Omitir archivos exclusivos de Mac (.DS_Store, __MACOSX, archivos ._) | Activado |
| Comprimir › Unir letras separadas (NFC, corrige acentos) | Activado |
| Comprimir › Sustituir caracteres no válidos en Windows (: ? *, etc.) | Activado |
| Comprimir › Guardar tal cual los archivos ya comprimidos (fotos, vídeos) | Activado |
| Extraer › Codificación de nombres | Detectar automáticamente |
| Extraer › Omitir archivos exclusivos de Mac (.DS_Store, __MACOSX, archivos ._) | Activado |
| Extraer › Mover el archivo comprimido a la Papelera tras extraer | Desactivado |
| Ubicación › Guardar resultados | Junto al original |
| Ubicación › Mostrar en Finder al terminar | Activado |

## Permisos

Ninguno.

## Conviene saber

- Por qué se rompen los nombres: muchas herramientas de Windows guardan los nombres en la página de códigos local (CP949 para coreano, Shift_JIS para japonés, GBK o Big5 para chino) sin indicarlo, y macOS los lee con otra codificación. El plugin deduce la codificación a partir de los propios nombres, usando los idiomas de tu Mac como pista. Si se equivoca, elige la codificación en la ventana de compresión.
- De Mac a Windows: los nombres se escriben en UTF-8 con los caracteres compuestos (NFC), se sustituyen los caracteres que Windows no admite (`\ / : * ? " < > |`) y se dejan fuera los archivos exclusivos de Mac. Si quien lo recibe usa un Windows antiguo en otro idioma, elige su codificación en Ajustes.
- Los nombres que la Utilidad de Archivo dejó ilegibles, como “∫∏∞Ìº≠”, vuelven a su forma original (“보고서”). También se corrigen los archivos y carpetas de dentro.
- Los zip con contraseña la piden. Si el archivo tiene un solo elemento en la raíz, se extrae tal cual; si no, todo va a una carpeta con el nombre del archivo.
- Todavía no se pueden crear 7z, RAR ni zip con contraseña. Esos formatos solo se pueden extraer.

---

Otros plugins: [Ajuste de ventanas](windowsnap.md) · [Ordenar barra de menús](menubartidy.md) · [Captura](capture.md) · [Notas](memo.md) · [Sin reposo](keepawake.md) · [Cronómetro](stopwatch.md) · [Monitor del sistema](systemmonitor.md) · [Compañero de la barra de menús](buddy.md) · [Batería](battery.md) · [Convertir archivos](convert.md) · [Limpiar teclado](keyclean.md) · [Espacio de trabajo](workspace.md) · [Proximidad del iPhone](proximity.md) · [Sonidos de eventos](eventsounds.md)

[Todos los plugins](README.md) · [README de Magic Notch](../../../docs/i18n/README.es.md)
