# Job Search — Databáze a vyhledávání nabídek práce

Nástroj pro ukládání a vyhledávání pracovních nabídek. Všechna data jsou uložena jako
JSON soubory v adresáři `work/search/` — žádná externí databáze.

Základní funkčnost je realizována kompletně v cli skriptu, tento je dále používán tui aplikací pro pohodlnou práci s databází, ale také integrován pro přímé použití v AI - model přímo vidí nabídky a může je třeba přehledně kategorizovat, navrhnout a označit pro mne zajímavé atd. 

Vytvořeno pomocí OpenCode a opensource cloud modelu DeepSeek během 15 minut s použitím 3 promptů, kromě praktického využití autorem demonstruje funkční rozdělení na výkonnou cli + samostatnou tui + integraci cli s AI modelem pomocí /commands a skill.

[![TUI recording](work/search/jobsearch_tui.gif)](work/search/jobsearch_tui.gif)** — Záznam terminálového TUI v akci
  
## Struktura

| Soubor | Co je uvnitř |
|---|---|
| `work/search/sources.json` | Zdroje: `id`, název, `base_url`, parsery, `enabled` |
| `work/search/queries.json` | Uložené dotazy: `id`, název, `source`, `url`, `max_pages`, `enabled` |
| `work/search/offers/<id>.json` | jedna nabídka = jeden soubor; `id` je `<source>-<advert>` |
| `work/search/js` | Python 3 CLI (pouze stdlib) |
| `work/search/tui` | Interaktivní TUI nad `js` (whiptail) |
| `work/search/browser_fetch.mjs` | Fallback přes lokální Chromium, když HTTP selže/je blokováno |

## Příkazy

Spouští se z kořenového adresáře repozitáře:

```bash
./work/search/js <příkaz>
```

nebo po nainstalování přes `install.sh`:

```bash
jobsearch <příkaz>
jobsearch-tui <spuštění TUI>
```

### Seznam příkazů

```bash
./work/search/js search                # projít všechny zapnuté dotazy, najít nové nabídky
./work/search/js search it-cz          # jen jeden dotaz
./work/search/js download              # stáhnout detaily všech nabídek bez detailu
./work/search/js download --id jobs-cz-ff7c2cf8   # detail jedné nabídky
./work/search/js download --all        # stáhnout znovu i stažené (aktualizace)
./work/search/js list                  # seznam nabídek (tabulka)
./work/search/js list --status new --limit 20
./work/search/js show jobs-cz-ff7c2cf8 # celý detail: popis, poznámky, historie
./work/search/js note jobs-cz-ff7c2cf8 "zajímalo by mě, kolik je lidí v týmu"
./work/search/js respond jobs-cz-ff7c2cf8 --channel email --text "posláné CV"
./work/search/js mark jobs-cz-ff7c2cf8 rejected --note "moc daleko"
./work/search/js sources               # vypsat zdroje
./work/search/js queries               # vypsat dotazy
```

### Stavy nabídky

`new` → `seen` → `interested` → `applied` → `interview` → `accepted`
/ `rejected` / `ghosted`, plus `archived`. `respond` přiřadí `applied`
(pokud už není dál) a zapíše odpověď; `mark` nastaví cokoliv z `STATUSES`
ve `js` a zapíše `status_history`.

### Zdroje a dotazy

**Jobs.cz (zdroj `jobs-cz`)**

Vyhledávací URL mají tvar:

```
https://beta.jobs.cz/prace/<keyword-slug>/?workLocationIds[]=M<kód>;<radius>
```

Keyword v cestě je `it` (obor IT), `programator`, `devops`, … (slug bez
diakritiky). Lokality (kódy z autocomplete v prohlížeči):

| Lokalita | kód |
|---|---|
| Třinec | `M278582` |
| Český Těšín | `M279572` |
| Frýdek-Místek | `M278432` |
| Ostrava | `M283941` |

Víc lokalit najednou = opakovat parametr `workLocationIds[]`. Stránkování
`&page=2`.

Detail stránky nesou JSON-LD `JobPosting` (titulek, popis, firma,
lokalita, plat, `datePosted`, `validThrough`, `employmentType`). Parser je
`jsonld_jobposting`.

**JenPráce.cz (zdroj `jenprace-cz`)**

Zatím jen záznam v `sources.json`, `enabled: false`, bez parseru. Až bude
URL struktura ověřená v prohlížiči, doplní se parser a zapne.

### TUI

Interaktivní obdoba CLI — spouští se v terminálu (potřebuje `whiptail`, `python3` a tty):

```bash
./work/search/tui
```

Hlavní menu:

- **Procházet nabídky** — filtr (všechny / stav / dotaz / text / bez detailu)
  → seznam nabídek → akce nad vybranou nabídkou:
  - **Zobrazit detail** (scrollovatelný textbox; u delšího textu zavře `Tab` + `Enter`)
  - **Otevřít originál v Chromiu** (URL nabídky v prohlížeči)
  - **Stáhnout / aktualizovat detail**
  - **Přidat poznámku**
  - **Zaznamenat odpověď** (kanál + text, posun na `applied`)
  - **Změnit stav** (vybraný status + volitelná poznámka)
- **Hledat** — spustí všechny zapnuté dotazy nebo jeden vybraný; po hledání
  nabídne stažení detailů nových nabídek
- **Stáhnout detaily** — chybějící / `--all` / konkrétní ID
- **Zdroje**, **Dotazy** — výpis jako v CLI

Ovládání: šipky / `Tab` / `Enter`, `Esc` nebo `<Zpět>` vrací o úroveň výš.
Prohlížeč jde přebít proměnnou `BROWSER` (výchozí je `chromium`, případně
`xdg-open`). TUI jen volá `js`, takže data a stavy jsou stejné jako v CLI
a OpenCode příkazech.

### OpenCode příkazy

V repozitáři jsou definované slash příkazy v `.opencode/commands/job/`:

| Příkaz | Co dělá |
|---|---|
| `/job/search [id-dotazy …]` | projve dotazy, stáhne detaily nových nabídek, vypíše nové |
| `/job/download [--id ID \| --all]` | stáhne chybějící detaily |
| `/job/browse [filtry]` | vypíše nabídky (předá argumenty `js list`) |
| `/job/show <id>` | celý detail nabídky |
| `/job/note <id> <text>` | přidá poznámku |
| `/job/respond <id> <kanál> [text]` | zaznamená odpověď, posun na `applied` |
| `/job/mark <id> <status> [poznámka]` | nastaví stav |

Příkazy jen předají prompt agentovi; ten spustí `./work/search/js …`. Fungují
v aktuální session a dají se kombinovat s argumenty (`/job/browse --status new`).

### Když stránky nejdou stáhnout

`fetch()` zkouší HTTP (`urllib`), a při chybě (403/429/… nebo krátká
odpověď) si zavolá `node browser_fetch.mjs <url>`, který stránku otevře
v lokálním Chromiu (snap, headless, playwright). Vynutit prohlížeč lze
`JOBSEARCH_BROWSER=always ./work/search/js search`.

### Co to nedělá

- Nepřihlašuje se nikam, neposílá odpovědi na inzeráty — jen ukládá a značí.
- Nevytváří `work/offers/<den>-<firma>.md` poznámky (konvence `AGENTS.md`) —
  až bude potřeba u konkrétní odpovězené nabídky, dá se doplnit.
- Nefiltruje duplicity napříč zdroji (stejná firma na Jobs.cz a JenPráci =
  dvě nabídky).

## Demo

### GIF demos

- **[Demo GIF](work/search/jobsearch_demo.gif)** — Ukázka použití CLI příkazů (seznam, search, download, show, poznámka, stav)
- **[TUI demo](work/search/jobsearch_demo.gif)** — Interaktivní textový uživatelské rozhraní (alternativa k CLI)

### Cast recordings (asciinema)

- **[TUI recording](work/search/jobsearch_tui.gif)** — Terminální záznam provozování TUI (původní záznam pro referenci)

## Instalace OpenCode příkazů a skill

Tento repozitář obsahuje instalační skript pro nastavení OpenCode příkazů a skill:

```bash
./install.sh
```

Příkazy se nainstalují do `~/.config/opencode/commands/job/` a skill do
`~/.config/opencode/skills/job-search/`. Po spuštění `opencode reload` budou
k dispozici jako `/job/search`, `/job/download`, atd.

Pro odstranění:

```bash
./install.sh --uninstall
```

## Instalace CLI na PATH

```bash
./install.sh
```

Tím se vytvoří symlinky `$HOME/.local/bin/jobsearch` a
`$HOME/.local/bin/jobsearch-tui`, které ukazují na tento repozitář.
