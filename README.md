<div align="center">

<img src="docs/images/banner.png" alt="BrutJS - JavaScript Recon & Secret Hunter" width="100%">

# BrutJS

**Find every JavaScript file of a target, then hunt it for secrets, endpoints and exposed source maps — in one command.**

[![License: MIT](https://img.shields.io/badge/license-MIT-orange.svg)](LICENSE)
[![Bash](https://img.shields.io/badge/made%20with-bash-1f425f.svg)](brutjs.sh)
[![Platform](https://img.shields.io/badge/platform-linux%20%7C%20macOS%20%7C%20WSL-lightgrey.svg)](#installation)
[![CI](https://github.com/Brut-Security/BrutJS/actions/workflows/ci.yml/badge.svg)](https://github.com/Brut-Security/BrutJS/actions)
[![Version](https://img.shields.io/badge/version-2.0.0-ff5a1f.svg)](CHANGELOG.md)

[Features](#-features) · [Installation](#-installation) · [Usage](#-usage) · [HTML report](#-html-report) · [How it works](#-how-it-works) · [Docs](docs/USAGE.md) · [Contact](#-contact)

</div>

---

> ⚠️ **For authorized security testing only.** Use BrutJS on bug bounty targets that are in scope, or on systems you have written permission to test. See the [legal notice](#-legal-notice).

<p align="center">
  <img src="docs/images/terminal-scan.png" alt="BrutJS scanning a target in the terminal" width="780">
</p>

## ✨ Features

| | |
|---|---|
| 🔎 **Full JS discovery** | Active crawling (katana, depth-first + breadth-first) **and** passive sources (urlfinder, waymore, waybackurls) run in parallel |
| 🌐 **Subdomain mode** | `-s` enumerates subdomains (subfinder + assetfinder), probes live hosts and crawls them all |
| 🧬 **Content de-duplication** | Downloads every file and scans each *unique* file once, even if bundlers serve it from many URLs |
| 🔑 **4 secret scanners** | Built-in regex engine (16 patterns) + [mantra](https://github.com/Brosck/mantra), [SecretFinder](https://github.com/m4ll0k/SecretFinder), [jsecret](https://github.com/raoufmaklouf/jsecret) |
| 🧭 **Endpoint extraction** | Pulls paths and URLs out of the JS and highlights the interesting ones (`/api`, `/admin`, `graphql`, `oauth`, `debug` …) |
| 🗺️ **Source-map check** | Finds exposed `.map` files that leak original source code |
| 📊 **HTML report** | Self-contained, searchable dashboard with severity grouping, masked values and CSV export |
| 🛠️ **Auto-install** | Missing tool? BrutJS installs it (including Go and SecretFinder) and carries on |
| 🔐 **Authenticated scans** | Custom headers / cookies (`-H`) and proxy support (`-p`, works with Burp) |
| 🔔 **Notifications** | Telegram or Discord summary when a long scan finishes |

## 📦 Installation

### Option 1 — installer (recommended)

```bash
git clone https://github.com/Brut-Security/BrutJS.git
cd BrutJS
chmod +x installer.sh
./installer.sh
```

The installer sets up `git`, `curl`, `python3` and `pip`, copies `brutjs` to `/usr/local/bin`, adds Go / pip paths to your shell and installs every scanning tool. Run it as a **normal user** (it asks for `sudo` only where needed).

### Option 2 — one-liner

```bash
curl -fsSL https://raw.githubusercontent.com/Brut-Security/BrutJS/main/installer.sh | bash
```

### Option 3 — just run the script

```bash
chmod +x brutjs.sh
./brutjs.sh -d example.com      # missing tools are installed automatically on first use
```

### Managing tools

```bash
brutjs --check           # show which tools are installed / missing
brutjs --install-deps    # install everything now
brutjs --update          # reinstall / update every tool
./installer.sh --uninstall
```

**Requirements:** Linux, macOS or WSL · `bash` 4+ (macOS: `brew install bash`) · `curl` · `python3` · internet access. Go (≥ 1.22) is installed automatically if missing.

## 🚀 Usage

Running `brutjs` with no options shows a short quick-start. Use `brutjs -h` for everything.

<p align="center">
  <img src="docs/images/terminal-quickstart.png" alt="BrutJS quick start screen" width="640">
</p>

```bash
# Main domain only
brutjs -d example.com

# With subdomain enumeration, skip third-party libraries, 40 workers
brutjs -d example.com -s -x -t 40

# Authenticated scan through Burp, open the report when done
brutjs -d example.com -H "Cookie: session=abc123" -p http://127.0.0.1:8080 --open

# One JS file
brutjs -u https://example.com/assets/app.js

# A list of JS URLs (from gau, hakrawler, your own notes…)
brutjs -l js_urls.txt -m mantra,builtin

# Long scan with a Telegram ping at the end
TG_BOT_TOKEN=xxx TG_CHAT_ID=123 brutjs -d example.com -s --notify
```

### Options

| Option | Description |
|---|---|
| `-d, --domain <domain>` | Target domain — collect and scan all its JS |
| `-u, --url <url>` | Scan a single JS file |
| `-l, --list <file>` | Scan a list of JS URLs |
| `-s, --subs` | Enumerate subdomains first (subfinder + assetfinder) |
| `-m, --modules <list>` | `mantra`, `secretfinder`, `jsecret`, `builtin` or `all` (default) |
| `-o, --out <dir>` | Output directory (default `~/report/<domain>/`) |
| `-t, --threads <n>` | Parallel workers (default `20`) |
| `-D, --depth <n>` | katana crawl depth (default `5`) |
| `-H, --header <h:v>` | Custom header / cookie, repeatable |
| `-p, --proxy <url>` | Send traffic through a proxy (e.g. Burp) |
| `-x, --exclude-3p` | Drop jquery, bootstrap, analytics, CDN files… |
| `--no-crawl` | Skip active crawling |
| `--no-passive` | Skip urlfinder / waymore / waybackurls |
| `--fast` | Skip download, de-dupe and built-in analysis |
| `--timeout <sec>` | Per-request timeout (default `15`) |
| `--open` | Open the HTML report in your browser when done |
| `--notify` | Telegram / Discord summary (`TG_BOT_TOKEN`, `TG_CHAT_ID`, `DISCORD_WEBHOOK`) |
| `--no-install` | Never auto-install missing tools |
| `--check` · `--install-deps` · `--update` | Tool management |
| `-q, --quiet` · `-v, --version` · `-h, --help` | Misc |

More recipes in **[docs/USAGE.md](docs/USAGE.md)**.

## 📊 HTML report

Every scan writes a self-contained `report.html` (no external requests, works offline) to `~/report/<domain>/`.

<p align="center">
  <img src="docs/images/report-overview.png" alt="Report overview" width="49%">
  <img src="docs/images/report-secrets.png" alt="Report secrets tab" width="49%">
</p>

- **Overview** — severity donut, top secret types, files with most findings, scan details
- **Secrets** — filter by severity / type, search, values **masked by default** with Reveal / Copy, CSV export
- **Endpoints** — All / Interesting / Paths / Full URLs, tagged (`api`, `admin`, `graphql`, `auth`, `debug`…)
- **JS Files** — findings per file, duplicate detection
- **Source Maps**, **Subdomains** (live / no response) and raw **Scanner Output**
- Dark / light theme · press `/` to search · print-friendly

<p align="center">
  <img src="docs/images/report-endpoints.png" alt="Report endpoints tab" width="70%">
</p>

👉 Try it without scanning anything: open [`examples/sample-report.html`](examples/sample-report.html) (demo data, all values are fake).

Results folder layout:

```
~/report/example.com/
├── report.html              ← open this
├── report.md                  plain-text summary
├── final_js.txt               every JS URL found
├── unique_js.txt              unique by content
├── builtin_secrets.txt  mantra_results.txt  secretfinder_results.txt  jsecret_results.txt
├── endpoints.txt  api_endpoints.txt  sourcemaps.txt  subdomains.txt
├── jsfiles/                   downloaded JS files
└── old_<date_time>/           previous results of the same target
```

Scanning the same domain again moves earlier results into `old_<date_time>/` — nothing is overwritten.

## 🧠 How it works

```mermaid
flowchart LR
    A[Input<br/>-d domain · -u url · -l list] --> B{-s ?}
    B -- yes --> C[subfinder + assetfinder<br/>httpx live hosts]
    B -- no --> D[main domain + www]
    C --> E
    D --> E[katana crawl<br/>urlfinder · waymore · waybackurls<br/><i>run in parallel</i>]
    E --> F[Filter JS · scope · live check]
    F --> G[Download + de-duplicate<br/>by content hash]
    G --> H[Built-in analysis<br/>secrets · endpoints · source maps]
    G --> I[mantra · SecretFinder · jsecret]
    H --> J[(report.html<br/>report.md)]
    I --> J
```

### Built-in secret patterns

AWS access keys · Google API keys · Slack tokens · GitHub tokens · Stripe live secret & publishable keys · JWTs · private keys · Telegram bot tokens · SendGrid keys · Twilio SIDs · Mailgun keys · Firebase databases · S3 buckets · credentials in URLs · generic `apiKey / secret / token / password` assignments (marked *review*).

Findings are labelled **High / Medium / Low** so you triage the dangerous ones first. The generic pattern is intentionally noisy — **always verify manually**.

## 🧪 Development

```bash
make lint     # shellcheck
make test     # offline smoke test against examples/demo-site (no internet needed)
make install  # install to /usr/local/bin
```

The smoke test serves `examples/demo-site` (fake secrets) on localhost and checks the whole pipeline: collection, de-duplication, detection, endpoint extraction, source maps and report generation. CI runs the same on every push.

Contributions are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md).

## 🩺 Troubleshooting

| Problem | Fix |
|---|---|
| `command not found: katana` after install | Open a new terminal, or `source ~/.bashrc` (adds `~/go/bin` to PATH) |
| Go tool install fails | Check `go version` (needs ≥ 1.22); run `brutjs --update` |
| `httpx` behaves strangely | Python's `httpx` CLI shadows ProjectDiscovery's — BrutJS prefers `~/go/bin/httpx` automatically |
| SecretFinder import errors | `pip3 install --user --break-system-packages -r ~/.brutjs/SecretFinder/requirements.txt lxml_html_clean` |
| Few JS files found | Raise `-D`, add `-s`, or pass cookies with `-H` for logged-in areas |
| Scan hammers the target | Lower `-t` (workers) and respect the program's rate limits |

## 🙏 Credits

BrutJS orchestrates excellent open-source tools: [katana](https://github.com/projectdiscovery/katana), [subfinder](https://github.com/projectdiscovery/subfinder), [httpx](https://github.com/projectdiscovery/httpx), [urlfinder](https://github.com/projectdiscovery/urlfinder) (ProjectDiscovery), [waybackurls](https://github.com/tomnomnom/waybackurls) and [assetfinder](https://github.com/tomnomnom/assetfinder) (tomnomnom), [waymore](https://github.com/xnl-h4ck3r/waymore) (xnl-h4ck3r), [mantra](https://github.com/Brosck/mantra) (Brosck), [jsecret](https://github.com/raoufmaklouf/jsecret) (raoufmaklouf) and [SecretFinder](https://github.com/m4ll0k/SecretFinder) (m4ll0k). Please star and support them.

## ⚖️ Legal notice

BrutJS is provided for **authorized security testing and education**. You are responsible for complying with all applicable laws and with each program's rules and scope. Do not use secrets you discover beyond what the program allows to prove impact. The authors accept no liability for misuse.

## 📬 Contact

**Brut Security** — *THINK OFFENSIVE*

[Website](https://brutsecurity.com) · [Email](mailto:info@brutsecurity.com) · [LinkedIn](https://linkedin.com/company/brutsecurity) · [X](https://x.com/brutsecurity) · [Instagram](https://instagram.com/brut_security) · [Telegram](https://t.me/brutsecurity) · [GitHub](https://github.com/Brut-Security)

Created by **Saumadip Mandal (Brut)** — Founder, Brut Security.

<div align="center"><sub>If BrutJS helps your recon, give it a ⭐</sub></div>
