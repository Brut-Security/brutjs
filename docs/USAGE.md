# BrutJS — usage guide

Short version: `brutjs -d example.com`. This guide covers the recipes you will actually use.

## 1. Choosing a mode

| You have… | Run |
|---|---|
| A domain, small scope | `brutjs -d example.com` |
| A wildcard scope (`*.example.com`) | `brutjs -d example.com -s` |
| One interesting bundle | `brutjs -u https://example.com/assets/app.js` |
| JS URLs from another tool | `brutjs -l js_urls.txt` |

`-s` adds subdomain enumeration (subfinder + assetfinder), probes live hosts with httpx and crawls all of them. Without `-s`, only `example.com` and `www.example.com` are used, and URLs from other subdomains are filtered out.

## 2. Picking scanners

`-m` takes a comma-separated list: `builtin`, `mantra`, `secretfinder`, `jsecret` or `all` (default).

```bash
brutjs -d example.com -m builtin             # fastest, no external scanners
brutjs -d example.com -m mantra,jsecret      # skip the slower SecretFinder
```

`SecretFinder` and `jsecret` run once per file, so on huge scopes they dominate the runtime — combine with `-x` to skip third-party libraries.

## 3. Authenticated scanning

Pass any header or cookie; it is sent by the crawler, the live-check and the downloader.

```bash
brutjs -d app.example.com -H "Cookie: session=abc123" -H "Authorization: Bearer eyJ..."
```

Logged-in areas often ship extra bundles (admin panels, feature-flagged code), so this frequently finds files an anonymous crawl misses.

## 4. Burp / proxy

```bash
brutjs -d example.com -p http://127.0.0.1:8080
```

Traffic from katana, httpx and curl goes through the proxy, so every request lands in your HTTP history. (Passive sources — Wayback, urlfinder, waymore — talk to third-party archives, not the target, and are not proxied.)

## 5. Large scopes

- Raise workers: `-t 40` (lower it if the target rate-limits you)
- Skip noise: `-x`
- Skip active crawling when you only want archived URLs: `--no-crawl`
- Skip archives when you only want a fresh crawl: `--no-passive`
- Just scan, don't analyse: `--fast`

## 6. Reading the results

Open `~/report/<domain>/report.html`.

1. **Overview** — start with the red banner (high-severity findings) and exposed source maps
2. **Secrets** — filter *High*, press **Reveal**, validate
3. **Endpoints → Interesting** — feed these into your IDOR / auth / SSRF testing
4. **JS Files** — files with the most findings first; duplicates are flagged
5. **Scanner Output** — raw mantra / SecretFinder / jsecret output when you want the original context

### Triage rules of thumb

- Treat **Generic secret (review)** as a lead, not a finding
- Publishable keys (`pk_live_…`, Google Maps keys) are usually public by design — check for missing restrictions instead
- A JWT in JS is only interesting if it is long-lived or privileged
- Exposed source maps: download the `.map`, extract `sourcesContent`, then grep the rebuilt source for routes and keys

### Validating a key safely

Only validate what the program allows. Many programs accept proof that a key is *live* and forbid using it further. Do the minimum needed to prove impact, never access user data, and report immediately through the official channel.

## 7. Notifications

```bash
export TG_BOT_TOKEN="123456:ABC..."   # from @BotFather
export TG_CHAT_ID="123456789"
brutjs -d example.com -s --notify

# or Discord
export DISCORD_WEBHOOK="https://discord.com/api/webhooks/..."
```

Only a one-line summary (counts and duration) is sent — never the secrets themselves.

## 8. Scheduling re-scans

```bash
# every day at 03:00
0 3 * * * /usr/local/bin/brutjs -q -d example.com -s -x --notify
```

Each run archives the previous results into `old_<date_time>/`, so you can diff `final_js.txt` between runs to spot **new JS files** — a great signal that a feature just shipped.

## 9. Environment variables

| Variable | Purpose |
|---|---|
| `BRUTJS_HOME` | Where BrutJS keeps SecretFinder (default `~/.brutjs`) |
| `SECRETFINDER` | Path to `SecretFinder.py` if installed elsewhere |
| `TG_BOT_TOKEN`, `TG_CHAT_ID` | Telegram notifications |
| `DISCORD_WEBHOOK` | Discord notifications |

## 10. Exit behaviour & files

BrutJS never deletes your results. Re-running the same target moves earlier files into `old_<date_time>/` inside the same folder. Downloaded JS is kept in `jsfiles/` (file name = hash of the URL; `index.tsv` maps hash → URL).
