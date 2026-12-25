---
description: Set a job offer status: /job/mark <id> <status> [note]
---

Set job offer $1 to status `$2`.

Note for the transition: $3

Allowed statuses: new, seen, interested, applied, interview, rejected, ghosted, accepted, archived.

Run `./work/search/js mark` for offer `$1` with status `$2` and `--note` set to the note above, then confirm the new status and the recorded history entry.
