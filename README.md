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
   original again if it was changed. After the `Patch Status Changed. Checksum` step it does not check again.
   So `watch` keeps the original file in place during the check, swaps in the translated one at that exact
   moment (it reads the game's `Player.log`), and puts the original back when you close the game.
3. When the game updates its texts, `watch` notices the download and rebuilds the patch automatically
   when you close the game.

Nothing is injected into the game process and no game executable is modified.

## ⚠️ Risks

- This is an online game with an anti-cheat (ACE) and its own protection. Changing game files may break
  the terms of service, and **a ban is possible**. Try it with a secondary account first.
- **Link your account** (Hive, Google, etc.) before you play with the patch.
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
when you pick that language. Right now: **Spanish** (`translations/es`, ~5,200 texts: UI, skills, items, missions,
shop, events, tutorials; the story is not included) plus its `glossary.tsv` of names and terms.
Corrections and new languages are welcome as pull requests in the same format (see below).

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

## For people adapting this to other games

- Engine: Unity 6000.3.22f1, IL2CPP. The bundles have their Unity version stripped (`0.0.0`), so UnityPy needs
  `FALLBACK_UNITY_VERSION`.
- Patch system: `StreamingAssets/patches/` overrides `bundles/`. Catalog `patch.standalonewindows64.json`
  with an xxHash64 of the whole file per bundle; `MakePatchList` → download → `Checksum` → load.
- The table bundle is read lazily after it is opened: swapping it after that makes Unity report
  `file is corrupted`. The swap has to happen between `Checksum` and the load.
- The process is protected by the anti-cheat: `Get-Process` cannot read its path or start time.

## Credits

Technique inspired by [mt-en-applier](https://github.com/Aikiooo/mt-en-applier) (file-based patch with a watcher).
Unity bundle handling by [UnityPy](https://github.com/K0lb3/UnityPy).
