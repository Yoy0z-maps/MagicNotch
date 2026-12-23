# Texto de las guías de plugins (Español)
UI = dict(
    install_line="Instálalo desde el icono de la barra de menús → **Tienda de plugins…** → **{name}** → **Instalar extensión**.",
    h_shots="Capturas de pantalla", h_how="Cómo se usa", h_keys="Atajos", th_key="Atajo", th_action="Acción",
    h_settings="Ajustes", settings_intro="Ábrelos en **Ajustes → {name}**. Abajo están los valores por omisión.",
    th_setting="Ajuste", th_default="Por omisión", on="Activado", off="Desactivado",
    h_perms="Permisos", h_notes="Conviene saber",
    others="Otros plugins", all_plugins="Todos los plugins", back="README de Magic Notch",
    th_plugin="Plugin", th_what="Qué hace",
    save_folder="Carpeta de destino", desktop="Escritorio", clap_toggle="Activar o desactivar la detección de palmadas",
)

INDEX = dict(
    title="Plugins de Magic Notch",
    intro="Los plugins añaden funciones a Magic Notch. Instala solo los que quieras desde la Tienda de plugins, sin actualizar la app. Cada guía explica qué hace el plugin, con capturas, atajos y ajustes.",
    h_install="Instalar un plugin",
    install=[
        "Haz clic en la varita mágica de la barra de menús y elige **Tienda de plugins…**.",
        "Elige un plugin o busca por nombre o por lo que quieres hacer (por ejemplo, “zip” o “captura”). Cada plugin tiene una descripción y capturas.",
        "Haz clic en **Instalar extensión**. El plugin se activa al momento. Si necesita Accesibilidad o Grabación de pantalla, justo después de instalarlo se abre una ventana de permisos: haz clic en **Permitir…** y macOS te lo preguntará o abrirá la sección correspondiente de Ajustes del Sistema. Los demás permisos, como el micrófono o la cámara, los pide macOS la primera vez que uses esa función.",
    ],
    manage="Para desactivar un plugin, abrir sus ajustes o quitarlo, usa la Tienda de plugins o **Ajustes → Plugins**. Los ajustes de cada plugin aparecen en la barra lateral de Ajustes con su nombre.",
    h_updates="Actualizaciones",
    updates="Magic Notch busca actualizaciones de plugins una vez al día y las descarga en segundo plano (puedes desactivarlo en Ajustes → Plugins). Una actualización descargada se aplica la próxima vez que abras Magic Notch. Solo se instalan plugins firmados por el desarrollador de Magic Notch, después de verificarlos.",
    h_trouble="Si algo falla",
    trouble=[
        "Mantén pulsada ⌥ (Opción) al abrir Magic Notch para arrancar sin plugins. Después desactiva o quita el plugin en Ajustes → Plugins.",
        "Si Magic Notch se cierra al cargar un plugin, ese plugin se desactiva automáticamente la próxima vez que lo abras y el notch te dice cuál fue.",
        "¿Vienes de la 0.x? Si usabas las funciones de Magia integradas, el plugin Magia se instala solo, con tus ajustes.",
    ],
)

plugins = dict(
    windowsnap=dict(
        one="Coloca ventanas en mitades, cuartos o tercios arrastrándolas o con un atajo.",
        steps=[
            "Cuando se te pida, permite **Accesibilidad** para Magic Notch (o haz clic en **Solicitar permiso** en Ajustes → Ajuste de ventanas). Hace falta para mover ventanas de otras apps.",
            "Arrastra una ventana por su barra de título hasta un borde o una esquina de la pantalla. Verás dónde quedará; suéltala para colocarla.",
            "O pulsa `⌃⌥` con una flecha o una letra (consulta la tabla). Las mismas posiciones están en el icono de la barra de menús → Ajuste de ventanas.",
        ],
        keys_note="Las letras siguen la forma de la pantalla: `U` `I` arriba y `J` `K` abajo para los cuartos; `D` `F` `G` para los tercios de izquierda a derecha; `E` `R` `T` para los dos tercios.",
        perms="**Accesibilidad**, para mover y cambiar el tamaño de las ventanas de otras apps.",
        notes=[
            "Zonas de arrastre: el borde izquierdo o derecho da una mitad, el borde superior maximiza, una esquina da un cuarto y el borde inferior un tercio.",
            "`⌃⌥⌫` devuelve la ventana al tamaño que tenía antes de colocarla.",
            "Con varias pantallas, `⌃⌥⌘←` y `⌃⌥⌘→` llevan la ventana a la pantalla anterior o siguiente.",
            "Si Ajustes indica que un atajo no se pudo registrar, otra app ya lo usa. Cámbialo en esa app o usa el arrastre.",
        ],
    ),
    menubartidy=dict(
        one="Esconde tras una flecha los iconos de la barra de menús que casi no usas.",
        steps=[
            "Al instalarlo, aparece una flecha a la izquierda de la varita mágica en la barra de menús. En macOS 26 también aparece un separador (|).",
            "Mantén pulsada ⌘ y arrastra los iconos que quieras ocultar a la izquierda de la flecha. En macOS 27 también puedes activarlos en la lista **Apps que ocultar** de **Ajustes → Barra de menús**. En macOS 26, arrástralos a la izquierda del separador.",
            "Haz clic en la flecha para ocultarlos. Vuelve a hacer clic para mostrarlos.",
        ],
        perms="En macOS 27 se usa **Accesibilidad** para leer la posición de los iconos y qué apps tienen iconos en la barra de menús. En macOS 26 no hace falta.",
        notes=[
            "En macOS 27, los iconos ocultos salen por completo de la barra de menús. Una app que abras mientras están ocultos se ve normalmente, salvo que esté en Apps que ocultar.",
            "Cuando la barra de menús está llena, macOS mete los iconos que no caben en su botón «. Si la flecha también acaba ahí, haz clic en « y luego en la flecha, o usa la lista Apps que ocultar de Ajustes.",
            "En macOS 27, Magic Notch debe estar en la carpeta Aplicaciones para ocultar iconos.",
            "Los elementos propios de macOS, como el reloj o el Centro de control, nunca se ocultan. Los que macOS muestra un rato, como el indicador del Modo Juego, pueden desaparecer también mientras los iconos están ocultos.",
            "En macOS 26, deja el separador a la izquierda de la flecha. Solo se ocultan los iconos que quedan a la izquierda del separador.",
            "Después de mostrarlos, los iconos se ocultan solos a los 10 segundos. Si el puntero está en la barra de menús, espera un poco más. Cambia el tiempo o desactívalo en Ajustes.",
            "El notch no se abre mientras arrastras iconos de la barra de menús o ventanas. Solo se abre al arrastrar archivos o texto.",
        ],
    ),
    capture=dict(
        one="Capturas, anotaciones y grabación de pantalla al estilo de CleanShot.",
        extra_shots=[("../../screenshots/{code}/capture.jpg", "El editor: flechas, números, texto, resaltado, desenfoque y tachado")],
        steps=[
            "La primera vez, activa Magic Notch en **Ajustes del Sistema → Privacidad y seguridad → Grabación de pantalla y audio del sistema** y vuelve a abrir Magic Notch.",
            "Pulsa `⌥⇧4` y arrastra para capturar un área. `⌥⇧5` captura una ventana y `⌥⇧3` toda la pantalla.",
            "Aparece una vista rápida en la esquina. Cópiala, guárdala, edítala o fíjala, o arrástrala directamente a otra app. Haz doble clic para editarla.",
            "Pulsa `⌥⇧7` para grabar la pantalla. Para terminar, haz clic en el temporizador rojo de la barra de menús o vuelve a pulsar `⌥⇧7`.",
        ],
        perms="**Grabación de pantalla y audio del sistema** (obligatorio). **Micrófono** y **Cámara** solo si los añades a las grabaciones. **Accesibilidad** solo para el desplazamiento automático y para mostrar las teclas.",
        notes=[
            "Editor: flechas, líneas, rectángulos, elipses, texto, números, resaltador, desenfoque y tachado. **Fondo** añade margen, degradado, esquinas redondeadas y sombra. Mantén Mayúsculas para líneas rectas, arrastra con ⌘ para mover, Suprimir para borrar y ⌘Z para deshacer.",
            "Captura con desplazamiento (`⌥⇧6`): elige un área y desplázate despacio hacia abajo dentro del marco rojo. Con Accesibilidad permitida puede desplazarse sola. Pulsa `⌥⇧6` otra vez para terminar.",
            "Las capturas fijadas flotan sobre las demás ventanas. Desplázate para hacer zoom, haz doble clic para cerrar y activa el clic a través para trabajar debajo.",
            "Al terminar de grabar, recorta el principio y el final o exporta un GIF desde la vista rápida. Haz clic con ⌥ en el temporizador rojo para descartar la grabación.",
            "`⌥⇧8` copia el texto del área que elijas (OCR). `⌥⇧9` copia el color bajo el puntero como código hexadecimal.",
            "Las capturas se guardan en PNG en el Escritorio. Elige otra carpeta en Ajustes. Con el guardado automático desactivado, solo **Guardar** en la vista rápida crea un archivo.",
        ],
    ),
    compress=dict(
        one="Zip que se abren bien en Windows, y zip de Windows sin nombres ilegibles.",
        steps=[
            "Haz clic en el icono de la barra de menús → **Comprimir** → **Abrir ventana de compresión**.",
            "Suelta archivos o carpetas en **Comprimir** para crear un zip compatible con Windows, o en **Extraer** para descomprimir. Suelta los archivos con nombres rotos en **Corregir nombres ilegibles**.",
            "También puedes hacer clic derecho en un archivo de la bandeja de archivos, o hacer clic derecho en un archivo comprimido en el Finder → **Abrir con** → **Magic Notch**.",
        ],
        perms="Ninguno.",
        notes=[
            "Por qué se rompen los nombres: muchas herramientas de Windows guardan los nombres en la página de códigos local (CP949 para coreano, Shift_JIS para japonés, GBK o Big5 para chino) sin indicarlo, y macOS los lee con otra codificación. El plugin deduce la codificación a partir de los propios nombres, usando los idiomas de tu Mac como pista. Si se equivoca, elige la codificación en la ventana de compresión.",
            "De Mac a Windows: los nombres se escriben en UTF-8 con los caracteres compuestos (NFC), se sustituyen los caracteres que Windows no admite (`\\ / : * ? \" < > |`) y se dejan fuera los archivos exclusivos de Mac. Si quien lo recibe usa un Windows antiguo en otro idioma, elige su codificación en Ajustes.",
            "Los nombres que la Utilidad de Archivo dejó ilegibles, como “∫∏∞Ìº≠”, vuelven a su forma original (“보고서”). También se corrigen los archivos y carpetas de dentro.",
            "Los zip con contraseña la piden. Si el archivo tiene un solo elemento en la raíz, se extrae tal cual; si no, todo va a una carpeta con el nombre del archivo.",
            "Todavía no se pueden crear 7z, RAR ni zip con contraseña. Esos formatos solo se pueden extraer.",
        ],
    ),
    magic=dict(
        one="Coloca ventanas con una palmada, tu iPhone o un gesto, y reproduce sonidos para eventos.",
        steps=[
            "Abre **Ajustes → Magia**. Los sonidos de eventos y la disposición de ventanas están desactivados hasta que los actives.",
            "En **Disposición de ventanas**, decide qué app va en qué lugar de cada pantalla y pruébalo con **Probar ahora**.",
            "Elige qué inicia la disposición: dos palmadas, que tu iPhone registrado se acerque, o juntar y separar las manos delante de la cámara.",
            "En **Sonidos**, elige un sonido para eventos como conectar el cargador, batería baja, conectar un dispositivo Thunderbolt o que la pantalla entre en reposo.",
        ],
        perms="Solo se piden para las funciones que actives: **Micrófono** (palmadas), **Bluetooth** (cercanía del iPhone), **Cámara** (gesto de manos), **Automatización** y **Accesibilidad** (mover ventanas de otras apps).",
        notes=[
            "La detección de palmadas solo mide el volumen del sonido. No se graba ni se guarda nada. Ajusta la sensibilidad si no detecta las palmadas o reacciona a otros ruidos.",
            "Para usar la proximidad, haz clic en **Buscar dispositivos cercanos** y elige tu iPhone. Funciona por Bluetooth aunque la pantalla esté en reposo.",
            "El gesto de manos mantiene la cámara encendida (luz verde) mientras está activado. La posición de las manos se analiza solo en este Mac.",
            "{chime} cambia un ajuste de macOS. Para recuperar el sonido de carga, desactiva esa opción antes de quitar el plugin.",
            "Los ajustes de Magic Notch 0.x y de la app MacMagic se conservan.",
        ],
    ),
    memo=dict(
        one='Apunta notas rápidas con el botón de notas del notch o con ⌃⌥N.',
        steps=[
            'Abre el notch y haz clic en el botón de notas a la izquierda del pin, en la barra superior. También puedes pulsar `⌃⌥N` desde cualquier sitio.',
            'Escribe una nota y pulsa Retorno. Se guarda arriba de la lista. Mientras escribes, el notch no se cierra aunque el puntero salga.',
            'Pasa el puntero por una nota para copiarla, editarla o eliminarla. También puedes editarla con doble clic o desde el menú contextual.',
        ],
        perms='Ninguno.',
        notes=[
            'Las notas se guardan solo en este Mac, en `~/Library/Application Support/MagicNotch/Memo/memos.json`, y nunca se envían a ningún sitio. Solo tu cuenta de usuario puede leer el archivo.',
            'Al eliminar una nota, aparece **Deshacer** abajo durante unos segundos. **Ajustes → Notas → Eliminar todo** no se puede deshacer.',
            '**Ajustes → Notas → Exportar como archivo de texto** guarda todas las notas con su fecha en un archivo de texto.',
            'Lo que estabas escribiendo se conserva al cerrar el notch. Pulsa Esc para cerrarlo.',
            'Requiere Magic Notch 1.2.0 o posterior. Actualiza desde el icono de la barra de menús → **Buscar actualizaciones…**.',
        ],
    ),
)
