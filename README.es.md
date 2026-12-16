# TOUGEN ANKI Crimson Inferno – Parche de idioma

**[Read in English](README.md)**

Juega a la versión japonesa de PC de **TOUGEN ANKI Crimson Inferno** (桃源暗鬼 Crimson Inferno, DMM GAMES) en **español, inglés, francés, alemán, italiano, portugués, indonesio, tailandés, coreano o chino**, o en tu propio idioma.

> Proyecto fan no oficial, sin relación con Com2uS ni G Holdings. Para uso personal y sin ánimo de lucro.
> **No incluye archivos del juego**: los scripts crean el parche a partir de los archivos que ya tienes en tu PC.

## Cómo funciona

El cliente japonés ya trae las tablas de texto de 12 idiomas, en JSON sin cifrar, dentro de
`Tougenanki_Data/StreamingAssets/patches/data/gamedata@table.standalonewindows64.assets`
(`game_data/table/lang/<idioma>/string_*.json`). Siempre muestra las de `jpn` y no tiene menú de idioma.

1. `setup` copia el idioma que elijas en el hueco de `jpn`. Donde ese idioma aún no tiene texto, usa los
   idiomas de respaldo (por defecto, inglés y luego japonés). El resultado es un bundle nuevo en `work/`.
2. En cada arranque, el juego compara ese bundle con el catálogo del servidor (xxHash64) y, si se ha cambiado,
   vuelve a bajar el original. Cuando termina esa comprobación ya no vuelve a mirarlo.
   Por eso `watch` deja el original durante la comprobación, pone el traducido justo al terminar
   (leyendo el `Player.log` del juego) y vuelve a dejar el original al cerrar el juego.
3. Cuando el juego actualiza sus textos, `watch` detecta que el archivo ya no es suyo (lo ha descargado el juego), no lo pisa y regenera el parche solo al cerrar el juego. Esa partida sale en el idioma original; la siguiente, ya traducida.

No se inyecta nada en el proceso del juego ni se modifica ningún ejecutable.

Probado en DMM GAMES con la versión 113766 (diciembre de 2026).

## ⚠️ Riesgos

- Es un juego online con anticheat (ACE) y protección propia. Cambiar archivos del juego puede ir contra
  las condiciones de uso y **puede haber baneo**, aunque es poco probable.
- Úsalo bajo tu responsabilidad.

## Requisitos

- Windows 10/11 y la versión de PC del juego (probado en DMM GAMES; las versiones de Steam y Google Play Games PC deberían usar el mismo cliente).
- [Python 3](https://www.python.org/downloads/) (marca *Add python.exe to PATH* al instalarlo).
  `setup` instala por ti la librería [UnityPy](https://github.com/K0lb3/UnityPy).

## Instalación

1. Descarga este repositorio (*Code → Download ZIP*) y descomprímelo donde quieras, por ejemplo en `Documentos\TougenAnki-LangPatch`.
2. Abre el juego una vez, deja que descargue sus datos y ciérralo.
3. Ejecuta **`setup.bat`**. Busca la carpeta del juego (o te la pide) y te pregunta el código de idioma (`es` para español).

## Jugar

1. Ejecuta **`watch.bat`** y deja su ventana abierta.
2. Abre el juego. En la ventana deberías ver:
   ```
   Game detected.
   Original in place.
   Waiting for the file check...
   Translation in place.
   ```
3. Al cerrar el juego: `Original restored.`

Si abres el juego **sin** `watch.bat`, simplemente sale en japonés (sin descargas).

### Automático (recomendado)

Ejecuta **`autostart-on.bat`** una vez (Windows pedirá permisos de administrador). Registra un evento de Windows
que lanza el vigilante, oculto, **cada vez que se abre el juego**, y el vigilante se cierra cuando cierras el juego.
El resto del tiempo no se ejecuta nada del parche. A partir de ahí solo tienes que abrir el juego como siempre
(desde DMM, etc.). Los mensajes van a `watch.log`. Para quitarlo: **`autostart-off.bat`**.

## Skins (opcional)

Cambia el aspecto de un personaje por otro modelo del juego: otra versión del mismo personaje
(p. ej. Shiki [Academia Ráksasa] → Shiki [Enki]), uno de sus trajes o un modelo de la historia o sin publicar.
Solo cambia, en el mismo archivo de tablas, qué modelo 3D carga cada personaje o traje, así que funciona con el
mismo vigilante. **Solo lo ves tú**: el servidor y los demás jugadores siguen viendo tu personaje y traje reales.

1. Cierra el juego. Abre `skins_list.txt` (lo crea `setup.bat`) para ver los nombres de los modelos de cada personaje.
2. Edita **`skins.txt`**, una línea por cambio: `modelo que tienes = modelo que quieres ver`, por ejemplo
   ```
   pc_oni_shiki01 = pc_oni_shiki03
   pc_momo_yomogi01 = pc_momo_yomogi01_costume01 icons
   ```
   Añade `icons` (o `iconos`) para cambiar también los iconos (solo si el destino es un personaje o traje con iconos propios).
3. Ejecuta **`skins.bat`** y abre el juego como siempre.

Para deshacerlo: borra la línea (o ponle `#` delante) y vuelve a ejecutar `skins.bat`, o usa **`remove-skins.bat`**
para quitarlas todas. Tras una actualización del juego, `setup` (lo lanza el vigilante) vuelve a poner tus skins solo.
Cambiar a otro personaje funciona, pero las animaciones de sus habilidades pueden verse raras.

## Desinstalar / volver al japonés

Cierra el juego, ejecuta **`restore.bat`** y borra esta carpeta. Si algo sale mal, el propio juego vuelve a
descargar el archivo original al arrancar.

## Idiomas

| Código | Idioma | Traducido (versión 113550) |
|---|---|---|
| `es` | Español (España) | ~66 % oficial, **~84 % con la traducción fan incluida** (todo menos la historia) |
| `eng` | Inglés | ~75 % |
| `fr` | Francés | ~67 % |
| `de` | Alemán | ~77 % |
| `it` | Italiano | ~67 % |
| `pt` | Portugués (Brasil) | ~66 % |
| `id` | Indonesio | ~67 % |
| `th` | Tailandés | ~67 % |
| `kor` | Coreano | ~99 % |
| `zh_cn` / `zh_tw` | Chino (simplificado / tradicional) | muchas entradas siguen con el texto japonés |

El resto de textos están marcados como `번역 중` ("traduciendo") o siguen en coreano en los archivos del juego.
Esos se rellenan con los idiomas de respaldo. La historia está casi entera; habilidades, misiones y tienda son
lo menos completo. Algunos textos son imágenes, van dentro de los menús o pueden venir del servidor, y se quedan en japonés.

Para ver las cifras actuales: `python tools\build_bundle.py stats work\original.assets`

### Traducciones fan incluidas

`translations/<idioma>/` contiene traducciones extra hechas para este proyecto. `setup` las usa solas cuando
eliges ese idioma. Ahora mismo: **español** (`translations/es`).

- 5.243 textos que el juego aún no tenía en español: interfaz, habilidades y estados, objetos, misiones,
  tienda y gacha, pase, eventos, tutoriales, ayuda y consejos de las pantallas de carga.
- Falta la historia: mensajería, charlas diarias, perfiles y voces de los personajes, descripciones de las
  fotocartas y resúmenes de los episodios. Ahí se ve el español oficial donde lo hay y, si no, el respaldo.
- `glossary.tsv` fija nombres y términos: nombres de personajes como en el español oficial del juego
  (nombre y apellido, `ô`/`û` para las vocales largas), `HP`, `Relevo`, `Rango` (ティア), `Comodín`, `Aturdimiento`...
- Cada archivo es `{"clave": "texto"}` y se llama como la tabla del juego.

Se aceptan correcciones e idiomas nuevos como pull request con el mismo formato (ver abajo). Antes de
enviarlos, compruébalos: `python tools\build_bundle.py check work\original.assets translations\es`
(avisa si falta o sobra alguna etiqueta o marcador, o si queda texto en japonés).

### Elegir el respaldo

Por defecto, lo que falta sale en inglés y, si tampoco está, en japonés. Para cambiarlo, por ejemplo para ver japonés en su lugar:

```
powershell -ExecutionPolicy Bypass -File setup.ps1 -Lang es -Fallback jpn
```

## Cualquier otro idioma (tu propia traducción)

Puedes añadir un idioma que el juego no tiene (catalán, gallego, ruso...) o rellenar los huecos de uno existente:

1. Exporta un idioma base junto al texto japonés:
   ```
   python tools\build_bundle.py dump work\original.assets mi_traduccion --lang eng
   ```
   Sale un JSON por tabla:
   ```json
   "oni_shiki01_skill_1_name": { "jpn": "狂暴化", "eng": "Berserk", "translation": "" }
   ```
2. Rellena `"translation"`. Los vacíos se ignoran, así que puedes ir poco a poco.
   Respeta las etiquetas y marcadores tal cual: `{0}`, `%s`, `<color=...>`, `\n` y los números.
3. Genera el parche con tu carpeta (idioma base + tus textos por encima):
   ```
   powershell -ExecutionPolicy Bypass -File setup.ps1 -Lang eng -Overrides "C:\ruta\a\mi_traduccion"
   ```
   Las fuentes del juego cubren caracteres latinos y japoneses; otros alfabetos pueden salir como cuadrados.

Los archivos se llaman como las tablas del juego (`string_skill_battle.json`, `string_item.json`,
`string_common.json`...), así que puedes empezar por lo más importante (interfaz, habilidades, objetos).

## Mantener la traducción al día tras una actualización

Cuando el juego se actualiza, el vigilante regenera el parche solo: lo que ya estaba traducido se conserva
(las traducciones van por clave) y los textos nuevos salen en el idioma de respaldo. Para traducir solo lo nuevo:

1. Con el juego cerrado, ejecuta **`update-translations.bat`**. Crea la carpeta `todo\` con un JSON por tabla
   que solo lleva lo que falta, marcado con `"status"`:
   - `new`: texto que ha llegado con la actualización.
   - `changed`: ha cambiado el japonés de un texto que ya tenías traducido. Lleva el japonés de antes
     (`jpn_before`), el nuevo (`jpn`) y tu traducción, para que la revises.
   - `missing`: lo que ya estaba sin traducir de antes.

   También lleva el inglés (`eng`) como referencia. Para dejar fuera tablas, por ejemplo la historia:
   `update-translations.bat -Skip messenger,scenario`
2. Rellena o corrige `"translation"`. Lo que dejes vacío se ignora.
3. Ejecuta **`update-translations.bat -Merge`**: copia lo que has rellenado a tu carpeta de traducciones
   (la de `Overrides` en `config.json`, o `translations\<idioma>`), comprueba etiquetas y marcadores y vuelve
   a generar el parche.

Cada vez que el juego cambia las tablas, `setup` guarda las anteriores en `work\original.prev.assets`; con ellas
se distinguen `new` y `changed`. La primera vez solo verás `missing`.

Lo mismo a mano:
```
python tools\build_bundle.py todo  work\original.assets todo --lang es --overrides translations\es --old work\original.prev.assets
python tools\build_bundle.py merge todo translations\es
python tools\build_bundle.py check work\original.assets translations\es
```

## Para quien quiera adaptarlo a otros juegos

- Motor: Unity 6000.3.22f1, IL2CPP. Los bundles llevan la versión de Unity borrada (`0.0.0`), así que UnityPy
  necesita `FALLBACK_UNITY_VERSION`.
- Sistema de parches: `StreamingAssets/patches/` tiene prioridad sobre `bundles/`. Catálogo
  `patch.standalonewindows64.json` con un xxHash64 del archivo completo por bundle; `MakePatchList` → descarga →
  `Checksum` → carga.
- El bundle de tablas se lee poco a poco después de abrirlo: si se cambia entonces, Unity dice
  `file is corrupted`. El cambio tiene que hacerse entre la comprobación y la carga, y todo el tramo
  `Checksum` → carga pasa en el mismo segundo. `watch` cambia el archivo al ver el 2.º
  `[Patch][MakePatchList] finished` (el 1.º es el de los recursos y el 2.º el de los datos), reintenta la copia
  cada 5 ms si el juego lo tiene bloqueado un instante y se pone en prioridad alta.
- Las skins cambian el campo `character_model` de `character_costume.json` (trajes) y `character_base_battle.json`
  (personajes) en el mismo bundle; los modelos están en `character_pc@<personaje>`.
- El anticheat protege el proceso: `Get-Process` no puede leer su ruta ni su hora de inicio.

## Archivos

| Archivo | Para qué sirve |
|---|---|
| `setup.bat` | Crea el parche en `work\` (y lo vuelve a crear con `-Auto` tras una actualización) |
| `watch.bat` | Vigilante: pone el parche en el momento justo y deja el original al cerrar |
| `autostart-on.bat` / `autostart-off.bat` | Arrancar el vigilante solo al abrir el juego (evento de Windows) |
| `restore.bat` | Vuelve a poner el archivo original del juego |
| `skins.bat` / `remove-skins.bat` / `skins.txt` | Skins opcionales |
| `update-translations.bat` | Traducir lo nuevo tras una actualización |
| `tools\build_bundle.py` | `stats`, `dump`, `build`, `todo`, `merge`, `check` |
| `tools\skins.py` | Lista y aplica las skins |
| `translations\<idioma>\` | Traducciones fan incluidas y su glosario |

Lo que se crea en tu PC (`config.json`, `work\`, `pylib\`, `todo\`, `watch.log`, `skins_list.txt`) no se sube al repositorio.

## Créditos

Técnica inspirada en [mt-en-applier](https://github.com/Aikiooo/mt-en-applier) (parche de archivos con vigilante).
Manejo de bundles de Unity con [UnityPy](https://github.com/K0lb3/UnityPy).
