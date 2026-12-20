# Changelog

All notable changes to BrutJS are documented here. Format based on [Keep a Changelog](https://keepachangelog.com/).

## [2.0.0] - 2026-12-20

First public release.

### Added
- One-command JS discovery for a domain (`-d`), single JS file (`-u`) or URL list (`-l`)
- Optional subdomain enumeration (`-s`) with subfinder + assetfinder and live-host probing
- Parallel collection: katana (depth-first + breadth-first), urlfinder, waymore, waybackurls
- Download + content-hash de-duplication so each unique file is scanned once
- Built-in scanner with 16 secret patterns, endpoint extraction and source-map detection
- Integration with mantra, SecretFinder and jsecret (`-m`)
- Self-contained HTML report (`report.html`) with severity grouping, search, masked values and CSV export
- Auto-install of missing tools (Go, katana, subfinder, httpx, urlfinder, waybackurls, assetfinder, waymore, mantra, jsecret, SecretFinder)
- `installer.sh` with `--uninstall`, plus `--check`, `--install-deps`, `--update`
- Custom headers (`-H`), proxy (`-p`), third-party filter (`-x`), Telegram / Discord notifications (`--notify`)
- Results stored in `~/report/<domain>/`, previous runs archived to `old_<date_time>/`
- Offline smoke test and GitHub Actions CI
