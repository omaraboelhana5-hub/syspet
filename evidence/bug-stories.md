# Bug stories (3 per team) — REAL bugs from YOUR runs only

Format per story: the real error (screenshot or pasted terminal output),
what you thought it was, what it really was, the fix (commit link).
Do not submit the example below as yours — replace it with your own.

## Story 1 — TODO: replace/keep only if this really happened to you
- Error: TODO paste the actual message, e.g. `docker: command not found`
  when starting from PowerShell on Windows.
- I thought: TODO …
- It really was: TODO … (Docker Desktop not installed / not running from WSL2)
- Fix: TODO … (commit/PR link)

## Story 2 — TODO
- Error:
- I thought:
- It really was:
- Fix:

## Story 3 — TODO
- Error:
- I thought:
- It really was:
- Fix:

## Good places to look when it breaks
- Empty web data → is the volume mounted? `docker compose exec web ls /usr/share/nginx/html/data`
- CPU always ~0 → are you reading the container's `/proc` instead of `/host/proc`?
- temp always "no sensor" → normal in VM/WSL; check `sensors` on the host.
- Guard never barks → baseline: the first run only *records* ports/hashes.
- awk header parsed as a number → brain must skip line 1 (`NR==1`).
