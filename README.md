# TOUGEN ANKI Crimson Inferno – Language Patch

**[Leer en español](README.es.md)**

Play the Japanese PC release of **TOUGEN ANKI Crimson Inferno** (桃源暗鬼 Crimson Inferno, DMM GAMES) in **Spanish, English, French, German, Italian, Portuguese, Indonesian, Thai, Korean or Chinese**, or in a language of your own.

> Unofficial fan project, not affiliated with Com2uS or G Holdings. For personal, non-commercial use.
> **No game files are included**: the scripts build the patch from the files already on your PC.

## How it works

The Japanese client already contains the text tables of 12 languages, as plain JSON inside
`Tougenanki_Data/StreamingAssets/patches/data/gamedata@table.standalonewindows64.assets`
(`game_data/table/lang/<language>/string_*.json`). It always shows the `jpn` ones and has no language menu.

1. `setup` copies the language you pick into the `jpn` slot. Where that language has no text yet,
   it uses the fallback languages (English, then Japanese by default). The result is a new bundle in `work/`.
2. On every launch, the game compares that bundle with the server catalog (xxHash64) and downloads the
   original again if it was changed. Once that check is over it does not look again.
   So `watch` keeps the original file in place during the check, swaps in the translated one right when it
   ends (it reads the game's `Player.log`), and puts the original back when you close the game.
3. When the game updates its texts, `watch` sees that the file is no longer its own (the game downloaded it),
   leaves it alone and rebuilds the patch when you close the game. That session runs untranslated; the next one is translated.

Nothing is injected into the game process and no game executable is modified.

Tested on DMM GAMES with version 113766 (December 2026).

## ⚠️ Risks

- This is an online game with an anti-cheat (ACE) and its own protection. Changing game files may break
  the terms of service, and **a ban is possible** but unlikely.
- Use it at your own risk.

## Requirements

- Windows 10/11 and the PC version of the game (tested on DMM GAMES; the Steam and Google Play Games PC builds should use the same client).
- [Python 3](https://www.python.org/downloads/) (tick *Add python.exe to PATH* when installing).
  `setup` installs the [UnityPy](https://github.com/K0lb3/UnityPy) library for you.

## Install

1. Download this repository (*Code → Download ZIP*) and extract it anywhere, for example `Documents\TougenAnki-LangPatch`.
2. Open the game once, let it download its data and close it.
3. Run **`setup.bat`**. It finds the game folder (or asks for it) and asks for the language code.

## Play

1. Run **`watch.bat`** and leave its window open.
2. Start the game. In the window you should see:
   ```
   Game detected.
   Original in place.
   Waiting for the file check...
   Translation in place.
   ```
3. When you close the game: `Original restored.`

If you start the game **without** `watch.bat`, it simply runs in Japanese (no download needed).

### Automatic (recommended)

Run **`autostart-on.bat`** once (Windows asks for administrator rights). It registers a Windows event that
starts the watcher, hidden, **every time the game starts**, and the watcher quits when the game closes.
Nothing of this patch runs the rest of the time. From then on you just open the game as usual (DMM, etc.).
Messages go to `watch.log`. To undo it: **`autostart-off.bat`**.

## Skins (optional)

Swap the look of a character for another of the game's models: another version of the same character
(e.g. Shiki [Rakshasa Academy] → Shiki [Enki]), one of their costumes, or one of the story/unreleased models.
It only changes, in the same table bundle, which 3D model each character or costume loads, so it rides on the
same watcher. **Only you see it**: the server and other players still see your real character and costume.

1. Close the game. Open `skins_list.txt` (created by `setup.bat`) to see the model names of each character.
2. Edit **`skins.txt`**, one line per swap: `model you have = model you want to see`, for example
   ```
   pc_oni_shiki01 = pc_oni_shiki03
   pc_momo_yomogi01 = pc_momo_yomogi01_costume01 icons
   ```
   Add `icons` to swap the character icons too (only when the target is a character or costume with its own icons).
3. Run **`skins.bat`**, then start the game as usual.

To undo: remove the line (or put `#` in front) and run `skins.bat` again, or run **`remove-skins.bat`** to drop
them all. After a game update, `setup` (run by the watcher) puts your skins back automatically.
Swapping to another character works but their skill animations may look odd.

## Uninstall / go back to Japanese

Close the game and run **`restore.bat`**, then delete this folder. If anything goes wrong, the game itself
downloads the original file again when it starts.

## Languages

| Code | Language | Translated (version 113550) |
|---|---|---|
| `es` | Spanish (Spain) | ~66 % official, **~84 % with the fan translation included** (everything but the story) |
| `eng` | English | ~75 % |
| `fr` | French | ~67 % |
| `de` | German | ~77 % |
| `it` | Italian | ~67 % |
| `pt` | Portuguese (Brazil) | ~66 % |
| `id` | Indonesian | ~67 % |
| `th` | Thai | ~67 % |
| `kor` | Korean | ~99 % |
| `zh_cn` / `zh_tw` | Chinese (simplified / traditional) | many entries are still the Japanese text |

The rest of the texts are marked `번역 중` ("translating") or are still in Korean in the game files.
Those are filled with the fallback languages. Story texts are almost fully translated; skills, missions and
shop are the least complete. Some texts are images, are built into the menus or may come from the server, so they stay in Japanese.

To see the current numbers: `python tools\build_bundle.py stats work\original.assets`

### Fan translations included

`translations/<language>/` holds extra translations made for this project. `setup` uses them automatically
when you pick that language. Right now: **Spanish** (`translations/es`).

- 5,243 texts the game did not have in Spanish yet: UI, skills and status effects, items, missions,
  shop and gacha, pass, events, tutorials, help and loading-screen tips.
- The story is not included: messenger, daily talks, character profiles and voice lines, photo card
  descriptions and episode summaries. Those show the official Spanish where it exists, otherwise the fallback.
- `glossary.tsv` fixes names and terms: character names as in the game's official Spanish (given name first,
  `ô`/`û` for long vowels), `HP`, `Relevo`, `Rango` (ティア), `Comodín`, `Aturdimiento`...
- Each file is `{"key": "text"}`, named after the game table.

Corrections and new languages are welcome as pull requests in the same format (see below). Check them before
sending: `python tools\build_bundle.py check work\original.assets translations\es`
(it reports missing or extra tags and placeholders, and Japanese left in a translation).

### Choosing the fallback

By default missing texts use English, then Japanese. To change it, for example to show Japanese instead:

```
powershell -ExecutionPolicy Bypass -File setup.ps1 -Lang es -Fallback jpn
```

## Any other language (your own translation)

You can add a language the game does not have (Catalan, Galician, Russian...) or fix the gaps of an existing one:

1. Export a base language next to the Japanese text:
   ```
   python tools\build_bundle.py dump work\original.assets my_translation --lang eng
   ```
   You get one JSON file per table:
   ```json
   "oni_shiki01_skill_1_name": { "jpn": "狂暴化", "eng": "Berserk", "translation": "" }
   ```
2. Fill in `"translation"`. Empty ones are ignored, so you can go little by little.
   Keep tags and placeholders exactly as they are: `{0}`, `%s`, `<color=...>`, `\n`, numbers.
3. Build with your folder (base language + your texts on top):
   ```
   powershell -ExecutionPolicy Bypass -File setup.ps1 -Lang eng -Overrides "C:\path\to\my_translation"
   ```
   The fonts in the game cover Latin and Japanese characters; alphabets outside those may show as boxes.

Files are named after the game tables (`string_skill_battle.json`, `string_item.json`, `string_common.json`...),
so you can start with the ones that matter most (UI, skills, items).

## Keeping a translation up to date after a game update

When the game updates, the watcher rebuilds the patch by itself: what was already translated is kept
(translations go by key) and new texts show the fallback language. To translate only what is new:

1. With the game closed, run **`update-translations.bat`**. It creates a `todo\` folder with one JSON per table
   holding only what is left, tagged with `"status"`:
   - `new`: text that came with the update.
   - `changed`: the Japanese of a text you had already translated changed. It carries the old Japanese
     (`jpn_before`), the new one (`jpn`) and your translation, so you can review it.
   - `missing`: what was already untranslated before.

   It also has the English (`eng`) for reference. To leave tables out, for example the story:
   `update-translations.bat -Skip messenger,scenario`
2. Fill in or fix `"translation"`. Empty ones are ignored.
3. Run **`update-translations.bat -Merge`**: it copies what you filled in into your translations folder
   (`Overrides` in `config.json`, or `translations\<language>`), checks tags and placeholders and rebuilds the patch.

Every time the game changes its tables, `setup` keeps the previous ones as `work\original.prev.assets`;
that is what tells `new` and `changed` apart. The first time you will only see `missing`.

The same by hand:
```
python tools\build_bundle.py todo  work\original.assets todo --lang es --overrides translations\es --old work\original.prev.assets
python tools\build_bundle.py merge todo translations\es
python tools\build_bundle.py check work\original.assets translations\es
```

## For people adapting this to other games

- Engine: Unity 6000.3.22f1, IL2CPP. The bundles have their Unity version stripped (`0.0.0`), so UnityPy needs
  `FALLBACK_UNITY_VERSION`.
- Patch system: `StreamingAssets/patches/` overrides `bundles/`. Catalog `patch.standalonewindows64.json`
  with an xxHash64 of the whole file per bundle; `MakePatchList` → download → `Checksum` → load.
- The table bundle is read lazily after it is opened: swapping it after that makes Unity report
  `file is corrupted`. The swap has to happen between the check and the load, and the whole
  `Checksum` → load stretch happens within one second. `watch` swaps the file when it sees the 2nd
  `[Patch][MakePatchList] finished` (the 1st is for resources, the 2nd for data), retries the copy every 5 ms
  if the game holds the file for a moment, and runs at high priority.
- Skins change the `character_model` field of `character_costume.json` (costumes) and `character_base_battle.json`
  (characters) in the same bundle; the models live in `character_pc@<character>`.
- The process is protected by the anti-cheat: `Get-Process` cannot read its path or start time.

## Files

| File | What it does |
|---|---|
| `setup.bat` | Builds the patch in `work\` (and rebuilds it with `-Auto` after an update) |
| `watch.bat` | Watcher: swaps the patch in at the right moment and puts the original back on close |
| `autostart-on.bat` / `autostart-off.bat` | Start the watcher only when the game starts (Windows event) |
| `restore.bat` | Puts the game's original file back |
| `skins.bat` / `remove-skins.bat` / `skins.txt` | Optional skins |
| `update-translations.bat` | Translate what is new after an update |
| `tools\build_bundle.py` | `stats`, `dump`, `build`, `todo`, `merge`, `check` |
| `tools\skins.py` | Lists and applies skins |
| `translations\<language>\` | Bundled fan translations and their glossary |

What gets created on your PC (`config.json`, `work\`, `pylib\`, `todo\`, `watch.log`, `skins_list.txt`) is not uploaded.

## Credits

Technique inspired by [mt-en-applier](https://github.com/Aikiooo/mt-en-applier) (file-based patch with a watcher).
Unity bundle handling by [UnityPy](https://github.com/K0lb3/UnityPy).
