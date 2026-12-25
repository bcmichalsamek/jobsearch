---
name: Job Search Utility
description: Use the work/search job-search CLI (./work/search/js) to run saved job queries, download offer details, browse and filter offers, and record notes, responses, and status changes.
---

# Job Search Utility (`work/search/`)

`work/search/` is a local job-offer database and search tool. It stores
everything as JSON files, there is no database. All commands run from the repo
root:

```bash
./work/search/js <command> [args]
```

The CLI output and stored field values are in Czech; this is expected.

## Data layout

| Path | Contents |
|---|---|
| `work/search/sources.json` | Sources: `id`, name, `base_url`, listing/detail parser names, `enabled` |
| `work/search/queries.json` | Saved searches: `id`, name, `source`, `url`, `max_pages`, `enabled`, last-run counters |
| `work/search/offers/<id>.json` | One offer per file; id is `<source>-<first 8 chars of advert id>` |
| `work/search/js` | Python 3 stdlib CLI (the only interface to use) |
| `work/search/tui` | Interactive whiptail TUI over `js` |
| `work/search/browser_fetch.mjs` | Local Chromium fallback used when HTTP fails/is blocked |

Do not edit files under `offers/` by hand — use `js`. When a command accepts an
offer id, a unique prefix also works.

## Commands

### Search and download

```bash
./work/search/js search                  # all enabled queries
./work/search/js search it-cz            # one or more query ids
./work/search/js search --pages 2        # override max_pages
./work/search/js download                # details for offers missing them
./work/search/js download --id jobs-cz-abcd1234
./work/search/js download --all          # re-download existing details
./work/search/js download it-cz          # only offers from these queries
```

- `search` stores new offers with status `new` and `detail_fetched: false`.
  It only updates listing fields of existing offers and updates query run
  metadata (`last_run`, `last_found`, `last_new`).
- `download` fetches each detail page and fills title, company, location,
  employment type, salary, posted/valid-through dates, and description from
  JSON-LD `JobPosting`.
- Both make network requests and sleep between them. Use a shell timeout of at
  least **300 seconds**.
- If HTTP fails (403/429/too short), the CLI automatically falls back to local
  headless Chromium. Force the browser with
  `JOBSEARCH_BROWSER=always ./work/search/js search`.
- A failed detail download sets `detail_error` on the offer and exits
  non-zero. Report failures; do not fake a successful download.

### Browse

```bash
./work/search/js list                                    # default limit 50
./work/search/js list --status new
./work/search/js list --status new interested            # multiple statuses
./work/search/js list --query it-cz
./work/search/js list --source jobs-cz
./work/search/js list --text python
./work/search/js list --not-downloaded
./work/search/js list --limit 20
./work/search/js list --json
```

- `--text` searches title, company, location, and description (case-insensitive).
- Table columns/format: id, status, detail-downloaded checkmark, first seen,
  title, company, location, then total count.
- Results are sorted newest `first_seen` first.

### Show one offer

```bash
./work/search/js show jobs-cz-abcd1234
```

Prints metadata, status, URL, queries, notes, responses, status history, and
the full wrapped description. If the description is missing, say so and run
`download --id <id>` first.

### Record notes, responses, and status

Allowed statuses:

`new`, `seen`, `interested`, `applied`, `interview`, `rejected`, `ghosted`,
`accepted`, `archived`

```bash
./work/search/js note <id> "text of the note"
./work/search/js respond <id> --channel email --text "sent CV"
./work/search/js respond <id> --channel phone --status interview --text "call booked"
./work/search/js mark <id> rejected --note "too far"
```

- `note` appends to `notes` without changing status.
- `respond` appends a response entry (`channel`, `text`, timestamp) and, by
  default, changes status to `applied` only if current status is `new`, `seen`,
  or `interested`; it leaves later statuses alone. `--status` forces another
  status. It only records the response — it sends nothing.
- `mark` sets any allowed status and appends to `status_history`. If `--note`
  is given, the note is recorded both in the transition and in `notes`.
- There is no undo command; verify the id is right before mutating.

### Sources and queries

```bash
./work/search/js sources
./work/search/js queries
```

To add a query, append an object to `work/search/queries.json` with a unique
`id`, `name`, `source`, search `url`, `max_pages`, and `enabled`. Then use the
`id` in `search <id>` / `list --query <id>`.

To add a source: add an entry to `work/search/sources.json`, implement listing
and/or detail parsers in `work/search/js` (`LISTING_PARSERS` / `DETAIL_PARSERS`),
and test with one query. Currently only `jobs-cz` (beta.jobs.cz) is enabled;
`jenprace-cz` is disabled and has no parser.

Jobs.cz search URLs use `workLocationIds[]=M<code>;<radius>` and paginate with
`&page=N`. Jobs.cz markup is not stable; update `parse_jobs_cz_listing` /
`jobposting_fields` in `js` if parsing breaks. Do not call Jobs.cz `/api/`
(robots disallow).

## When asked to work with offers

- **Search for new offers**: run `js search`, then `js download`, then report
  per-query found/new counts and a compact list of new offers (id, title,
  company, location, salary if present). Do not change statuses or add notes.
- **Show/browse**: use `list`/`show` and present a readable summary or full
  detail. Do not claim facts not in the stored data.
- **Record actions**: only after the user explicitly says what to record; use
  `js note`, `js respond`, or `js mark` as appropriate and confirm the saved
  result.
- The `/job/*` OpenCode commands in `.opencode/commands/job/` are thin
  wrappers that instruct the agent to run these same `js` commands.
- The utility does not log in anywhere, send applications, create separate
  markdown notes per offer, or deduplicate the same job across sources.
