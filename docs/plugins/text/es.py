# Texto de las guías de plugins (Español)
UI = dict(
    install_line="Instálalo con clic derecho en el icono de la barra de menús → **Tienda de plugins…** → **{name}** → **Instalar extensión**.",
    h_shots="Capturas de pantalla", h_how="Cómo se usa", h_keys="Atajos", th_key="Atajo", th_action="Acción",
    h_settings="Ajustes", settings_intro="Ábrelos en **Ajustes → {name}**. Abajo están los valores por omisión.",
    th_setting="Ajuste", th_default="Por omisión", on="Activado", off="Desactivado",
    h_perms="Permisos", h_notes="Conviene saber",
    others="Otros plugins", all_plugins="Todos los plugins", back="README de Magic Notch",
    th_plugin="Plugin", th_what="Qué hace",
    save_folder="Carpeta de destino", desktop="Escritorio", clap_toggle="Activar o desactivar la detección de palmadas",
    keys_change='Estos son los atajos predeterminados. Cámbialos o desactívalos en **Ajustes → Atajos de teclado**, donde también se avisa si alguno coincide con una función rápida de macOS.',
    keys_set='`—` significa que al principio no hay atajo. Asígnalos, cámbialos o desactívalos en **Ajustes → Atajos de teclado**, donde también se avisa si alguno coincide con una función rápida de macOS.',
)

INDEX = dict(
    title="Plugins de Magic Notch",
    intro="Los plugins añaden funciones a Magic Notch. Instala solo los que quieras desde la Tienda de plugins, sin actualizar la app. Cada guía explica qué hace el plugin, con capturas, atajos y ajustes.",
    h_install="Instalar un plugin",
    install=[
        "Haz clic derecho en la varita mágica de la barra de menús y elige **Tienda de plugins…**. (Un clic normal abre el notch.)",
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
        "¿Usabas el plugin Magia? Desde la 1.3 se divide en [Espacio de trabajo](workspace.md), [Proximidad del iPhone](proximity.md) y [Sonidos de eventos](eventsounds.md); al actualizar, se instalan los plugins de las funciones que usabas, con tus ajustes.",
    ],
)

plugins = dict(
    windowsnap=dict(
        one="Coloca ventanas en mitades, cuartos o tercios arrastrándolas o con un atajo.",
        steps=[
            "Cuando se te pida, permite **Accesibilidad** para Magic Notch (o haz clic en **Solicitar permiso** en Ajustes → Ajuste de ventanas). Hace falta para mover ventanas de otras apps.",
            "Arrastra una ventana por su barra de título hasta un borde o una esquina de la pantalla. Verás dónde quedará; suéltala para colocarla.",
            "O pulsa `⌃⌥` con una flecha o una letra (consulta la tabla). Las mismas posiciones están en el menú del clic derecho en el icono de la barra de menús → Ajuste de ventanas.",
        ],
        keys_note="Las letras siguen la forma de la pantalla: `U` `I` arriba y `J` `K` abajo para los cuartos; `D` `F` `G` para los tercios de izquierda a derecha; `E` `R` `T` para los dos tercios.",
        perms="**Accesibilidad**, para mover y cambiar el tamaño de las ventanas de otras apps.",
        notes=[
            "Zonas de arrastre: el borde izquierdo o derecho da una mitad, el borde superior maximiza, una esquina da un cuarto y el borde inferior un tercio.",
            "`⌃⌥⌫` devuelve la ventana al tamaño que tenía antes de colocarla.",
            "Con varias pantallas, `⌃⌥⌘←` y `⌃⌥⌘→` llevan la ventana a la pantalla anterior o siguiente.",
            "Si un atajo no hace nada, puede que otra app use la misma combinación. Elige otra en **Ajustes → Atajos de teclado** o usa el arrastre.",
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
        one="Haz capturas de pantalla, anótalas y graba la pantalla.",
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
            "Haz clic derecho en el icono de la barra de menús → **Comprimir** → **Abrir ventana de compresión**.",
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
    workspace=dict(
        one="Abre de una vez un grupo de apps y coloca cada una en su pantalla y lugar, con dos palmadas, un gesto con la mano o el menú.",
        steps=[
            "En **Ajustes → Espacio de trabajo**, en **Ubicación de las apps**, elige las apps que se abren y dónde va cada una (pantalla y posición: mitad izquierda, pantalla completa, etc.). Para empezar hay Safari y Notas como ejemplo.",
            "Haz clic en **Probar ahora** para comprobar que las apps quedan en su sitio. La primera vez, permite **Automatización** y **Accesibilidad** cuando macOS lo pida.",
            "En **Activadores**, elige cómo abrirlo: dos palmadas (micrófono) o juntar las manos y separarlas frente a la cámara (cámara). También puedes hacer clic derecho en la varita de la barra de menús → **Abrir espacio de trabajo ahora**.",
            "Para abrirlo cuando se acerque tu iPhone, instala también el plugin [Proximidad del iPhone](proximity.md).",
        ],
        keys_note="Con la detección de palmadas activada, `⌃⌥⌘M` la pausa y la reanuda; útil en reuniones o con música alta.",
        perms="Solo pide lo que necesitan las funciones que actives: **Micrófono** (palmadas), **Cámara** (gesto con la mano), **Automatización** y **Accesibilidad** (abrir apps y mover sus ventanas).",
        notes=[
            "Pegar una ventana a un borde de la pantalla o ajustar su tamaño con un atajo es cosa del plugin [Ajuste de ventanas](windowsnap.md). Espacio de trabajo abre varias apps a la vez y las coloca.",
            "La detección de palmadas solo mide el volumen. No se graba ni se guarda nada. Si no detecta palmadas o reacciona a otros sonidos, cambia la sensibilidad.",
            "Mientras el gesto con la mano está activado, la cámara permanece encendida (luz verde). La posición de las manos se analiza solo en este Mac.",
            "La ubicación de las apps y los ajustes de palmadas del antiguo plugin Magia, de Magic Notch 0.x y de la app MacMagic se conservan.",
        ],
    ),
    proximity=dict(
        one="Cuando tu iPhone registrado se acerca, activa la pantalla en reposo y abre tu espacio de trabajo.",
        steps=[
            "En **Ajustes → Proximidad del iPhone**, en **Buscar dispositivos cercanos**, haz clic en **Iniciar búsqueda**. La primera vez, macOS pide permiso de **Bluetooth**.",
            "Pon el iPhone junto al Mac, elígelo en la lista y haz clic en **Añadir**. Si hay varios dispositivos sin nombre, elige el de señal más fuerte (el número más cercano a 0).",
            "En **Al acercarse**, elige la **Distancia de detección** y activa o desactiva las acciones (**Activar la pantalla en reposo**, **Abrir espacio de trabajo**).",
        ],
        perms="Solo **Bluetooth**, para escuchar la intensidad de señal de los dispositivos cercanos.",
        notes=[
            "Un iPhone que ya está cerca al empezar la detección no cuenta como llegada. Actúa cuando te vas (la señal sigue débil durante un minuto) y vuelves.",
            "Tras ejecutarse una vez, no vuelve a hacerlo durante 10 minutos, así una señal inestable no activa la pantalla ni reabre apps una y otra vez.",
            "Si la pantalla está bloqueada, solo la activa y abre el espacio de trabajo después de que desbloquees (en 3 minutos).",
            "**Abrir espacio de trabajo** necesita el plugin [Espacio de trabajo](workspace.md). Sin él, solo se activa la pantalla.",
            "El iPhone cambia de vez en cuando su dirección Bluetooth. Un iPhone con nombre propio se vuelve a encontrar por el nombre, pero si sigue apareciendo “No visto desde que se abrió Magic Notch”, añádelo de nuevo.",
            "Solo escucha la intensidad de la señal; no guarda ni envía información del dispositivo ni ubicación. El iPhone registrado en el antiguo plugin Magia se conserva.",
        ],
    ),
    eventsounds=dict(
        one="Reproduce el sonido que elijas con el cargador, la batería, dispositivos Thunderbolt/USB, el reposo y más.",
        steps=[
            "Se activa nada más instalarlo. En **Ajustes → Sonidos de eventos**, activa o desactiva cada evento.",
            "Haz clic en **Elegir…** para usar tu propio archivo de sonido y en ▶ para oírlo. **Predeterminado** vuelve al sonido original.",
            "Para oír solo tus sonidos en lugar del sonido de carga de macOS, activa {chime}.",
        ],
        perms="No necesita permisos.",
        notes=[
            "{chime} solo se aplica mientras este plugin está activado. Si lo desactivas, lo eliminas o cierras Magic Notch, vuelve el sonido de carga.",
            "Los eventos de corriente, dispositivos y reposo solo despiertan al plugin cuando macOS los notifica, así que dejarlo activado casi no gasta batería.",
            "Los sonidos y los ajustes de activación del antiguo plugin Magia y de Magic Notch 0.x se conservan.",
        ],
    ),
    memo=dict(
        one="Apunta o dicta notas rápidas con el botón de notas del notch o con ⌃⌥N.",
        steps=[
            "Abre el notch y haz clic en el botón de notas a la izquierda del pin, en la barra superior. También puedes pulsar `⌃⌥N` desde cualquier sitio. El orden de los botones de la barra superior se cambia en **Ajustes → Apariencia → Botones de la barra superior**.",
            "Escribe una nota y pulsa Retorno. Se guarda arriba de la lista. Mientras escribes, el notch no se cierra aunque el puntero salga.",
            "Para hablar en lugar de escribir, pulsa el micrófono del campo de texto y habla; luego vuelve a pulsar el micrófono o pulsa Retorno.",
            "Pasa el puntero por una nota para copiarla, editarla o eliminarla. También puedes editarla con doble clic o desde el menú contextual.",
        ],
        perms="Los permisos de **Micrófono** y **Reconocimiento de voz** se piden solo la primera vez que dictas. Para escribir no hace falta ningún permiso.",
        notes=[
            "Las notas se guardan solo en este Mac, en `~/Library/Application Support/MagicNotch/Memo/memos.json`, y nunca se envían a ningún sitio. Solo tu cuenta de usuario puede leer el archivo.",
            "El dictado usa el reconocimiento de voz de Apple en este Mac; el audio nunca se guarda ni se envía. Cada idioma descarga su modelo de voz una sola vez, la primera vez. Puedes dictar hasta 2 minutos seguidos. Elige el idioma en **Ajustes → Notas → Idioma del dictado**.",
            "Al eliminar una nota, aparece **Deshacer** abajo durante unos segundos. **Ajustes → Notas → Eliminar todo** no se puede deshacer.",
            "**Ajustes → Notas → Exportar como archivo de texto** guarda todas las notas con su fecha en un archivo de texto.",
            "Lo que estabas escribiendo se conserva al cerrar el notch. Pulsa Esc para cerrarlo.",
            "Requiere Magic Notch 1.3.0 o posterior. Actualiza con clic derecho en el icono de la barra de menús → **Buscar actualizaciones…**.",
        ],
    ),
    keepawake=dict(
        one="Mantiene el Mac despierto hasta que lo apagues, durante un tiempo fijo o mientras ciertas apps estén abiertas.",
        steps=[
            "Abre el notch y pulsa el botón de la taza en la barra superior. También puedes activarlo desde el menú al hacer clic derecho en la varita mágica de la barra de menús.",
            "El botón grande lo activa con el tiempo predeterminado o lo apaga. Pulsa ∞, 15 min, 30 min, 1 h, 2 h o 5 h debajo para activarlo durante ese tiempo.",
            "Mientras está activo, el tiempo restante aparece junto al notch plegado. Cuando se acaba el tiempo o lo apagas, el Mac vuelve a dormir como siempre.",
        ],
        perms="Ninguno.",
        notes=[
            "**Condiciones de apps**: elige apps en Ajustes y se activará solo mientras estén abiertas (o solo cuando estén al frente). Al salir de la app, el Mac duerme como siempre. Por ejemplo, Keynote durante una presentación.",
            "Con batería, se apaga cuando el nivel baja del valor que elijas (10 % por omisión) y el notch te avisa. También puedes usar las condiciones de apps solo cuando esté enchufado.",
            "Con **Permitir que la pantalla se apague**, la pantalla se apaga como siempre y solo el Mac sigue despierto: ideal para descargas o música.",
            "Cerrar la tapa o elegir Reposo en el menú Apple sigue poniendo el Mac en reposo.",
        ],
    ),
    stopwatch=dict(
        one="Cronómetro, Pomodoro y temporizador en el notch.",
        steps=[
            "Abre el notch y pulsa el botón del cronómetro en la barra superior.",
            "Elige Cronómetro, Pomodoro o Temporizador y pulsa ▶. Sigue contando aunque pliegues el notch.",
            "Cuando termina una fase Pomodoro o el temporizador, el notch te avisa con un sonido. Pulsa el tiempo junto al notch plegado para volver a abrir esta pantalla.",
        ],
        perms="Ninguno.",
        notes=[
            "Pomodoro alterna 25 minutos de concentración con descansos cortos de 5 minutos, y tras 4 rondas toma un descanso largo de 15 minutos. Cambia los tiempos, las rondas y si la siguiente fase empieza sola en Ajustes.",
            "En el cronómetro, **Vuelta** registra tiempos parciales.",
            "La duración del temporizador se elige en la pantalla del notch (10 minutos por omisión).",
        ],
    ),
    systemmonitor=dict(
        one="Consulta en el notch el uso de CPU, GPU, memoria, red y disco, y las apps que más CPU usan.",
        steps=[
            "Abre el notch y pulsa el botón del indicador en la barra superior.",
            "CPU, GPU, memoria y red aparecen con un gráfico del último minuto. Debajo están el espacio libre en disco, la velocidad de lectura y escritura, el swap y la presión de memoria.",
            "A la derecha están las cinco apps que más CPU usan ahora mismo.",
        ],
        perms="Ninguno.",
        notes=[
            "Solo mide mientras esta pantalla está abierta en el notch, así que no consume recursos el resto del tiempo.",
            "Elige CPU, memoria o velocidad de descarga en **Mostrar junto al notch contraído** para medir cada 2 segundos y mostrarlo siempre junto al notch plegado.",
            "Es posible que no aparezcan procesos de otros usuarios ni algunos del sistema.",
            "No guarda ni envía nada.",
        ],
    ),
    buddy=dict(
        one="Un personaje simpático o una varita con destellos en la barra de menús que se acelera cuanto más trabaja la CPU.",
        steps=[
            "Haz clic derecho en la varita de la barra de menús y elige un personaje en **Compañero de la barra de menús**. Si dejas la varita, los efectos aparecen en ella.",
            "Cuanto más trabaja la CPU, más rápido se mueve el personaje, con efectos mayores al pasar del 20 %, 45 % y 75 %.",
            "Para ver la varita y un personaje a la vez, elige **Junto a la varita** en **Mostrar**, en los ajustes.",
        ],
        perms="Ninguno.",
        notes=[
            "Mide la CPU cada 2 segundos y se detiene mientras la pantalla está en reposo.",
            "Con Reducir movimiento activado en Ajustes del Sistema, se queda quieto y solo cambia el nivel de los efectos.",
            "Si desactivas o eliminas el plugin, vuelve la varita original.",
        ],
    ),
    battery=dict(
        one="Consulta la batería en detalle y recibe un aviso cuando llegue a la carga que quieres.",
        steps=[
            "Abre el notch y pulsa el botón de la batería en la barra superior. Verás el tiempo restante, la potencia del adaptador y del sistema, la temperatura, los ciclos y la capacidad máxima.",
            "Al llegar a tu objetivo de carga (80 % por omisión), el notch te avisa con un sonido: buen momento para desenchufar.",
            "También avisa si la batería baja de un nivel que elijas (20 % por omisión) o supera una temperatura (40 °C por omisión).",
        ],
        perms="Ninguno.",
        notes=[
            "Este complemento nunca detiene ni cambia la carga por sí mismo. Desde macOS 26.4 puedes fijar un límite de carga del 80 al 100 % en **Ajustes del Sistema → Batería → ⓘ junto a Carga**, y el complemento lee y muestra ese límite. **Cambiar límite…** abre ese ajuste.",
            "Mientras la carga está en pausa por el límite, verás algo como «Carga en pausa al 85 %».",
            "Por omisión, **Mostrar junto al notch contraído** muestra el nivel de batería solo al cargar. Puedes mostrarlo siempre o desactivarlo.",
            "La información de la batería solo se lee en este Mac; no se guarda ni se envía.",
        ],
    ),
    convert=dict(
        one="Convierte fotos y vídeos del Mac como HEIC, WebP y MOV a JPG, PNG, MP4 o GIF que se abren en cualquier parte.",
        steps=[
            "Haz clic derecho en una foto o un vídeo de la bandeja de archivos y elige **Convertir a JPG** u otra opción.",
            "O haz clic derecho en la varita mágica de la barra de menús → **Convertir archivos…** para abrir la ventana y suelta ahí los archivos. Elige en qué se convierten las fotos y los vídeos en la parte superior.",
            "El original no se toca y se crea un archivo nuevo con el mismo nombre. Si el nombre ya existe, se añade un número.",
        ],
        perms="Ninguno.",
        notes=[
            "Fotos: convierte HEIC, WebP, AVIF, JPEG XL, RAW y más a JPG o PNG. La rotación se aplica a la imagen y se conservan datos como la fecha de captura. La ubicación (GPS) se quita por omisión. Las zonas transparentes quedan en blanco en JPG.",
            "Vídeos: convierte los MOV HEVC y ProRes del iPhone a MP4 H.264/AAC para que se reproduzcan en Windows, Android y la web. Los GIF usan los primeros 30 segundos.",
            "Los archivos nuevos van a la misma carpeta que el original y se añaden a la bandeja de archivos al terminar. Cambia **Guardar en** en Ajustes.",
            "Todo se hace en este Mac; los archivos no se envían a ningún sitio.",
        ],
    ),
    keyclean=dict(
        one="Bloquea todas las teclas mientras limpias el teclado, para que no pase nada pulses lo que pulses.",
        steps=[
            "Primero permite el acceso de **Accesibilidad** a Magic Notch, desde la ventana que aparece tras instalar o con **Permitir…** en Ajustes → Limpiar teclado.",
            "Abre el notch, pulsa el botón del teclado en la barra superior y luego **Iniciar limpieza**. También puedes empezar desde el menú al hacer clic derecho en la varita mágica.",
            "Cuando la pantalla se oscurezca, limpia el teclado. Al terminar, mantén pulsado con el trackpad el botón **Mantén pulsado para terminar** de la pantalla.",
        ],
        perms="**Accesibilidad**: necesaria para bloquear las teclas.",
        notes=[
            "El teclado no puede terminar la limpieza, así que no se detiene por error mientras limpias. El tiempo que hay que mantener el botón (1,5 segundos por omisión) se cambia en Ajustes.",
            "Ajusta **Terminar automáticamente** entre 30 segundos y 5 minutos para que acabe solo. Incluso con **Hasta que termines**, acaba a los 15 minutos.",
            "Si la app deja de responder, macOS quita el bloqueo y el teclado vuelve a funcionar.",
            "El botón de encendido y Touch ID no se pueden bloquear. El trackpad sigue funcionando.",
        ],
    ),
)

# 1.3에서 나뉜 매직 플러그인의 안내 (docs/plugins/<언어>/magic.md)
MAGIC = dict(
    note="Desde Magic Notch 1.3, este plugin se divide en tres plugins.",
    th_old="Antigua Magia", th_new="Desde la 1.3",
    auto="Al actualizar a la 1.3, se instalan los plugins de las funciones que usabas, con tus ajustes, y se elimina el plugin Magia. Si lo tenías desactivado, solo se elimina: instala lo que necesites desde la Tienda de plugins. Magic Notch 1.0–1.2 puede seguir usando el plugin Magia.",
)
