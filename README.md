<p align="center">
  <img src="docs/icon.png" width="160" alt="Logo Vireo">
</p>

<h1 align="center">Vireo</h1>

<p align="center">
  Malý a rychlý spouštěč pro macOS. Stiskni <b>⌥⇧Mezerník</b> a piš.<br>
  <i>A small launcher for macOS (the interface is in Czech).</i>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-6E8B1F" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-SwiftUI-6E8B1F" alt="SwiftUI">
  <img src="https://img.shields.io/badge/licence-MIT-6E8B1F" alt="MIT">
</p>

<p align="center">
  <img src="docs/pocitani.png" width="680" alt="Počítání přímo v hledání">
</p>

## Co umí

- **Spouští** aplikace a hledá soubory
- **Pamatuje si** historii schránky a snippety
- **Počítá**, převádí jednotky a ukáže čas ve světě
- **Vytvoří heslo** a přepočítá barvu do RGB
- **Rozšíříš ho** vlastními módy
- **Nic neposílá** o tobě nikam, data zůstávají v počítači

<p align="center">
  <img src="docs/hesla.png" width="680" alt="Silná hesla">
</p>

<p align="center">
  <img src="docs/nastaveni.png" width="680" alt="Nastavení">
</p>

## Instalace

Potřebuješ Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/Universalin/vireo.git
cd vireo
./build.sh
cp -R build/Vireo.app /Applications/
open /Applications/Vireo.app
```

## Ovládání

| Klávesy | Co udělá |
|---|---|
| ⌥⇧Mezerník (lze změnit) | otevřít / zavřít |
| ⌘, | nastavení |
| ↑ ↓, Enter, ⌘1–9 | vybrat a spustit |
| `c ` | historie schránky (⌘S uloží jako snippet) |
| `s ` | snippety |
| `mody ` | seznam módů a vytvoření nového |
| `styl ` | výběr stylu (také v menu u ikony nahoře) |
| Tab | akce s výsledkem |
| ⌘L | velké písmo |
| `svet `, `ukoncit ` | čas ve světě, ukončení appky |
| `heslo 20` | silné náhodné heslo (neukládá se do historie) |
| `#ff8800` | barva v RGB |
| Esc | zpět / zavřít |

## Módy

Nejrychlejší začátek: napiš `mody ` a zvol **Vytvořit nový mód**. Cizí mód nainstaluješ
zkopírováním jeho složky do složky módů (menu u ikony → Složka s módy a daty).

Složka `~/Library/Application Support/Vireo/Mods/<název>/` se souborem `mod.json`.

Odkaz: `{ "keyword": "yt", "name": "YouTube", "url": "https://…?q={query}" }`

Skript: `{ "keyword": "datum", "name": "Datum", "script": "run.sh" }`. Skript běží v zsh, dotaz
dostane jako `$1` a vypisuje řádky `nadpis<TAB>popis<TAB>hodnota`.

**Pozor:** skriptový mód může na Macu dělat cokoliv. Instaluj jen módy, kterým věříš.

## Soukromí

Vše zůstává v počítači. Historie schránky (100 položek) je v nešifrovaném souboru
`clipboard.json`. Hesla označená správcem hesel jako tajná se neukládají.

## Ikona

Vyrenderovaná v Blenderu: `blender -b -P Art/ikona.py -- "$PWD/Art"`.

## Licence

MIT, viz `LICENSE`. Vlastní kód, název a vzhled.
