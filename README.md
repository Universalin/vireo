# Vireo

Jednoduchý spouštěč pro macOS 14+: aplikace, soubory, historie schránky, snippety a módy.

## Sestavení

    ./build.sh
    open build/Vireo.app

Potřebuje Xcode Command Line Tools (`xcode-select --install`).

## Co umí

Aplikace, soubory, historie schránky, snippety, módy, kalkulačka, převody jednotek, čas ve světě,
náhodná hesla a barvy.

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
