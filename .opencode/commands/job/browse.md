---
description: Browse stored job offers, optionally with filters
---

Run `./work/search/js list $ARGUMENTS` and present the results as a compact table with columns: id, status, detail-fetched, first seen, title, company, location. Include the total count.

Filters you can pass: `--status new` (or several statuses), `--query it-cz`, `--source jobs-cz`, `--text python`, `--not-downloaded`, `--limit N`, `--json`.

Do not change anything. If the list is empty, say so and show the available statuses/queries from `./work/search/js queries`.
