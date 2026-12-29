<p align="center"><a href="../en/memo.md">English</a> · <a href="../ko/memo.md">한국어</a> · <a href="../ja/memo.md">日本語</a> · <a href="../zh-Hans/memo.md">简体中文</a> · <a href="../zh-Hant/memo.md">繁體中文</a> · <b>Español</b> · <a href="../fr/memo.md">Français</a> · <a href="../de/memo.md">Deutsch</a> · <a href="../pt-BR/memo.md">Português</a> · <a href="../ru/memo.md">Русский</a></p>

# Notas

**Apunta o dicta notas rápidas con el botón de notas del notch o con ⌃⌥N.**

> Instálalo con clic derecho en el icono de la barra de menús → **Tienda de plugins…** → **Notas** → **Instalar extensión**.

Apunta una idea directamente en el notch, sin cambiar de app ni abrir ventanas.

- **Botón de notas a la izquierda del pin:** abre el notch y haz clic para ver tus notas. Pulsa **⌃⌥N** para abrirlas desde cualquier sitio
- **Área amplia para escribir:** Las notas largas se ven en varias líneas a la izquierda y ⌥Return añade una línea. Elige desde el notch si se cierra al guardar
- **Retorno para guardar:** escribe una nota corta y pulsa Retorno; se coloca arriba. Mientras escribes, el notch no se cierra aunque el puntero salga
- **Copiar, editar, eliminar:** pasa el puntero por una nota para ver los botones. Doble clic para editar; puedes deshacer un borrado durante unos segundos
- **Dictado:** pulsa el micrófono del campo de texto y habla; se escribe por ti. Funciona en tu Mac y el modelo de voz de cada idioma se descarga una vez
- **Exportar como texto:** exporta todas las notas a un archivo de texto desde Ajustes
- Las notas se guardan solo en este Mac. Los permisos de micrófono y reconocimiento de voz se piden solo la primera vez que dictas
- Requiere Magic Notch 1.3.0 o posterior

## Capturas de pantalla

<p align="center">
  <img src="../../../Plugins/Bundles/Memo/Store/1-notch.jpg" alt="Un área amplia para escribir junto a tus notas"><br>
  <sub>Un área amplia para escribir junto a tus notas</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Memo/Store/2-settings.jpg" alt="Atajo, idioma de dictado y exportar"><br>
  <sub>Atajo, idioma de dictado y exportar</sub>
</p>

## Cómo se usa

1. Abre el notch y haz clic en el botón de notas a la izquierda del pin, en la barra superior. También puedes pulsar `⌃⌥N` desde cualquier sitio. El orden de los botones de la barra superior se cambia en **Ajustes → Apariencia → Botones de la barra superior**.
2. Escribe una nota y pulsa Retorno. Se guarda arriba de la lista. Mientras escribes, el notch no se cierra aunque el puntero salga.
3. Para hablar en lugar de escribir, pulsa el micrófono del campo de texto y habla; luego vuelve a pulsar el micrófono o pulsa Retorno.
4. Pasa el puntero por una nota para copiarla, editarla o eliminarla. También puedes editarla con doble clic o desde el menú contextual.

## Atajos

| Atajo | Acción |
|---|---|
| `⌃⌥N` | Abrir notas |

Estos son los atajos predeterminados. Cámbialos o desactívalos en **Ajustes → Atajos de teclado**, donde también se avisa si alguno coincide con una función rápida de macOS.

## Ajustes

Ábrelos en **Ajustes → Notas**. Abajo están los valores por omisión.

| Ajuste | Por omisión |
|---|---|
| Abrir notas con un atajo | Activado |
| Cerrar el notch al guardar | Desactivado |
| Mostrar botón de dictado | Activado |
| Idioma del dictado | Seguir el idioma del Mac |

## Permisos

Los permisos de **Micrófono** y **Reconocimiento de voz** se piden solo la primera vez que dictas. Para escribir no hace falta ningún permiso.

## Conviene saber

- Las notas se guardan solo en este Mac, en `~/Library/Application Support/MagicNotch/Memo/memos.json`, y nunca se envían a ningún sitio. Solo tu cuenta de usuario puede leer el archivo.
- El dictado usa el reconocimiento de voz de Apple en este Mac; el audio nunca se guarda ni se envía. Cada idioma descarga su modelo de voz una sola vez, la primera vez. Puedes dictar hasta 2 minutos seguidos. Elige el idioma en **Ajustes → Notas → Idioma del dictado**.
- Al eliminar una nota, aparece **Deshacer** abajo durante unos segundos. **Ajustes → Notas → Eliminar todo** no se puede deshacer.
- **Ajustes → Notas → Exportar como archivo de texto** guarda todas las notas con su fecha en un archivo de texto.
- Lo que estabas escribiendo se conserva al cerrar el notch. Pulsa Esc para cerrarlo.
- Requiere Magic Notch 1.3.0 o posterior. Actualiza con clic derecho en el icono de la barra de menús → **Buscar actualizaciones…**.

---

Otros plugins: [Ajuste de ventanas](windowsnap.md) · [Ordenar barra de menús](menubartidy.md) · [Captura](capture.md) · [Comprimir](compress.md) · [Sin reposo](keepawake.md) · [Cronómetro](stopwatch.md) · [Monitor del sistema](systemmonitor.md) · [Compañero de la barra de menús](buddy.md) · [Batería](battery.md) · [Convertir archivos](convert.md) · [Limpiar teclado](keyclean.md) · [Espacio de trabajo](workspace.md) · [Proximidad del iPhone](proximity.md) · [Sonidos de eventos](eventsounds.md)

[Todos los plugins](README.md) · [README de Magic Notch](../../../docs/i18n/README.es.md)
