---
description: Run saved job-search queries and download details of new offers
---

Run the saved job searches and then download details for any newly found offers:

1. `./work/search/js search $ARGUMENTS` — use a shell timeout of at least 300s; queries run sequentially and may fall back to the local browser.
2. `./work/search/js download`

Then report:
- per-query line: found / new (from the search output)
- total new offers
- a compact list of new offers (id, title, company, location, salary if present)

Do not change offer statuses or add notes.
