#!/usr/bin/env bash
# =====================================================================
#  BrutJS - JavaScript Recon & Secret Hunting Framework
#  by Brut Security  |  THINK OFFENSIVE  |  https://brutsecurity.com
#  For authorized testing / in-scope bug bounty targets only.
# =====================================================================

VERSION="2.0.0"
set -o pipefail

BRUT_HOME="${BRUTJS_HOME:-$HOME/.brutjs}"
SF_PY="${SECRETFINDER:-$BRUT_HOME/SecretFinder/SecretFinder.py}"
# /usr/local/go first: an older distro Go in /usr/bin must not shadow the one we install
export PATH="/usr/local/go/bin:$PATH:$HOME/go/bin:$HOME/.local/bin"

# ---------------------------------------------------------------- colors
COLOR=0; [[ -t 1 ]] && COLOR=1
if [[ $COLOR -eq 1 ]]; then
  OR=$'\e[38;5;208m'; RD=$'\e[38;5;196m'; GN=$'\e[38;5;82m'
  YL=$'\e[38;5;220m'; BL=$'\e[38;5;75m';  DM=$'\e[2m'; BD=$'\e[1m'; NC=$'\e[0m'
  WH=$'\e[1;97m'; CY=$'\e[38;5;51m'
else
  OR=""; RD=""; GN=""; YL=""; BL=""; DM=""; BD=""; NC=""; WH=""; CY=""
fi

log()  { printf '%s[*]%s %s\n' "$BL" "$NC" "$*"; }
ok()   { printf '%s[+]%s %s\n' "$GN" "$NC" "$*"; }
warn() { printf '%s[!]%s %s\n' "$YL" "$NC" "$*"; }
err()  { printf '%s[-]%s %s\n' "$RD" "$NC" "$*" >&2; }
step() { printf '\n%s%s>> %s%s\n' "$OR" "$BD" "$*" "$NC"; }
have() { command -v "$1" >/dev/null 2>&1; }

# ---------------------------------------------------------------- banner
# block layout: logo, title and slogan share one center axis
bpad() { local p=$(( 2 + ($1 - $2) / 2 )); [[ $p -lt 0 ]] && p=0; printf '%*s' "$p" ''; }

banner() {
  [[ $QUIET -eq 1 ]] && return
  local GR=(214 208 208 202 196) i=0 line
  local name="JavaScript Recon & Secret Hunter" ver="v${VERSION}"
  local s1="by Brut Security" s2="THINK OFFENSIVE" s3="brutsecurity.com"
  local t2="${s1}  |  ${s2}  |  ${s3}"
  local W=${#t2} rule
  rule=$(printf '─%.0s' $(seq 1 "$W"))

  echo
  local apad; apad=$(bpad "$W" 42)               # ASCII art is 42 columns wide
  while IFS= read -r line; do
    if [[ $COLOR -eq 1 ]]; then printf '%s\e[38;5;%sm%s\e[0m\n' "$apad" "${GR[i]}" "$line"
    else printf '%s%s\n' "$apad" "$line"; fi
    i=$((i+1))
  done <<'BANNER'
 ____   ____   _   _  _____      _  ____  
| __ ) |  _ \ | | | ||_   _|    | |/ ___| 
|  _ \ | |_) || | | |  | |   _  | |\___ \ 
| |_) ||  _ < | |_| |  | |  | |_| | ___) |
|____/ |_| \_\ \___/   |_|   \___/ |____/ 
BANNER
  echo
  # title: bolt(2 cols) + space + name + 2 spaces + version
  printf '%s%s⚡ %s%s  %s%s%s\n' "$(bpad "$W" $((3 + ${#name} + 2 + ${#ver})))" "$BD$OR" "$name" "$NC" "$GN$BD" "$ver" "$NC"
  # colored slogan line
  printf '%s%s%s%s  %s|%s  %s%s%s%s  %s|%s  %s%s%s\n' "$(bpad "$W" "${#t2}")" \
    "$WH" "$s1" "$NC" "$DM" "$NC" "$RD$BD" "$s2" "$NC" "" "$DM" "$NC" "$CY" "$s3" "$NC"
  printf '%s%s%s%s\n\n' "$(bpad "$W" "$W")" "$OR" "$rule" "$NC"
}

# short screen shown when brutjs runs with no options
quick_help() {
  printf '  %sQuick start%s\n' "$BD$OR" "$NC"
  printf '    %sbrutjs -d example.com%s         scan a domain\n'                 "$CY" "$NC"
  printf '    %sbrutjs -d example.com -s%s      + subdomain enumeration\n'       "$CY" "$NC"
  printf '    %sbrutjs -u <js_url>%s            scan a single JS file\n'         "$CY" "$NC"
  printf '    %sbrutjs -l <file>%s              scan a list of JS URLs\n\n'      "$CY" "$NC"
  printf '  %s➜  Use %s-h%s%s to see all options and full details.%s\n\n' "$OR" "$BD$WH" "$NC" "$OR" "$NC"
}

usage() {
cat <<'USAGE'
USAGE:
  brutjs -d <domain> [options]       collect + scan all JS of a domain
  brutjs -u <js_url> [options]       scan a single JS file
  brutjs -l <file>   [options]       scan a list of JS URLs

INPUT (choose one)
  -d, --domain  <domain>    target domain (example.com)
  -u, --url     <url>       single JS file URL
  -l, --list    <file>      file containing JS URLs

OPTIONS
  -s, --subs                enumerate subdomains first (subfinder + assetfinder)
  -m, --modules <list>      scanners: mantra,secretfinder,jsecret,builtin | all (default: all)
  -o, --out     <dir>       output directory (default: ~/report/<domain>/)
  -t, --threads <n>         parallel workers (default: 20)
  -D, --depth   <n>         katana crawl depth (default: 5)
  -H, --header  <h:v>       custom header/cookie, repeatable (authenticated scans)
  -p, --proxy   <url>       proxy, e.g. http://127.0.0.1:8080 (Burp)
  -x, --exclude-3p          drop third-party libs (jquery, bootstrap, analytics...)
      --no-crawl            skip active crawling (katana)
      --no-passive          skip passive sources (urlfinder, waymore, wayback)
      --fast                skip download / dedupe / built-in analysis
      --timeout <sec>       per-request timeout (default: 15)
      --open                open the HTML report in your browser when done
      --notify              send summary to Telegram / Discord (see ENV)
      --no-install          do not auto-install missing tools
  -q, --quiet               no banner
      --check               show installed / missing tools
      --install-deps        install every dependency and exit
      --update              reinstall / update every tool and exit
  -v, --version             show version
  -h, --help                this help

ENV (optional)
  TG_BOT_TOKEN, TG_CHAT_ID   Telegram notification
  DISCORD_WEBHOOK            Discord notification
  SECRETFINDER=/path/SecretFinder.py

EXAMPLES
  brutjs -d example.com
  brutjs -d example.com -s -x -t 40
  brutjs -d example.com -s -m mantra,builtin -H "Cookie: session=abc"
  brutjs -u https://example.com/assets/app.js
  brutjs -l js_urls.txt -m jsecret --notify
USAGE
}

# ------------------------------------------------------------- defaults
DOMAIN=""; JSURL=""; JSLIST=""; SUBS=0; TOOLS="all"; OUTDIR=""; THREADS=20
DEPTH=5; EXCL=0; NO_CRAWL=0; NO_PASSIVE=0; FAST=0; NO_INSTALL=0; NOTIFY=0
QUIET=0; OPEN=0; TIMEOUT=15; PROXY=""; ACTION="run"; FORCE=0; HEADERS=()
UA="Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36"
HTTPX=""
JS_RE='\.m?js(\?|#|$)'
EXCL_RE='/(jquery|bootstrap|popper|angular|react|vue|lodash|moment|axios|polyfill|modernizr|gtag|gtm|analytics|fbevents|hotjar|clarity|recaptcha|fontawesome|swiper|slick|owl\.carousel|select2|datatables)[^/]*\.m?js|googleapis|gstatic|googletagmanager|google-analytics|cdnjs|jsdelivr|unpkg|cloudflare|facebook\.net'

# ============================================================ INSTALLER
SUDO=""; [[ $EUID -ne 0 ]] && have sudo && SUDO="sudo"

pkg_install() {
  if   have apt-get; then $SUDO apt-get update -qq >/dev/null 2>&1; $SUDO apt-get install -y -qq "$@" >/dev/null 2>&1
  elif have dnf;     then $SUDO dnf install -y -q "$@" >/dev/null 2>&1
  elif have pacman;  then $SUDO pacman -S --noconfirm --needed "$@" >/dev/null 2>&1
  elif have brew;    then brew install "$@" >/dev/null 2>&1
  else return 1; fi
}

pip_install() {
  have pip3 || pkg_install python3-pip python-pip python3 >/dev/null 2>&1
  pip3 install --user --break-system-packages -q "$@" 2>/dev/null || pip3 install --user -q "$@" 2>/dev/null
}

go_ok() {
  have go || return 1
  local minor; minor=$(go version 2>/dev/null | sed -E 's/.*go1\.([0-9]+).*/\1/')
  [[ "$minor" =~ ^[0-9]+$ && $minor -ge 22 ]]
}

install_go() {
  go_ok && return 0
  log "Installing Go (>= 1.22)"
  [[ "$(uname -s)" == "Linux" ]] || { pkg_install go golang golang-go; go_ok; return; }
  local arch ver tgz sum
  case "$(uname -m)" in x86_64) arch=amd64;; aarch64|arm64) arch=arm64;; armv*) arch=armv6l;; *) arch=amd64;; esac
  ver=$(curl -fsSL 'https://go.dev/VERSION?m=text' 2>/dev/null | head -1)
  [[ -z "$ver" ]] && ver="go1.23.4"
  # download and verify before touching the existing install
  tgz="$(mktemp)"
  sum=$(curl -fsSL "https://dl.google.com/go/${ver}.linux-${arch}.tar.gz.sha256" 2>/dev/null)
  if ! curl -fsSL "https://dl.google.com/go/${ver}.linux-${arch}.tar.gz" -o "$tgz" \
     || ! echo "$sum  $tgz" | sha256sum -c --status 2>/dev/null; then
    err "Go download failed or checksum mismatch - existing Go left untouched"
    rm -f "$tgz"; return 1
  fi
  $SUDO rm -rf /usr/local/go
  $SUDO tar -C /usr/local -xzf "$tgz"
  rm -f "$tgz"; hash -r
  go_ok
}

go_mod() {
  case "$1" in
    katana)      echo "github.com/projectdiscovery/katana/cmd/katana@latest";;
    subfinder)   echo "github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest";;
    httpx)       echo "github.com/projectdiscovery/httpx/cmd/httpx@latest";;
    urlfinder)   echo "github.com/projectdiscovery/urlfinder/cmd/urlfinder@latest";;
    waybackurls) echo "github.com/tomnomnom/waybackurls@latest";;
    assetfinder) echo "github.com/tomnomnom/assetfinder@latest";;
    mantra)      echo "github.com/brosck/mantra@latest";;
    jsecret)     echo "github.com/raoufmaklouf/jsecret@latest";;
  esac
}

find_httpx() {  # ProjectDiscovery httpx (not the python 'httpx' CLI)
  local c out
  for c in "$HOME/go/bin/httpx" "$(command -v httpx 2>/dev/null)"; do
    [[ -n "$c" && -x "$c" ]] || continue
    out=$("$c" -version 2>&1)
    if grep -qiE 'projectdiscovery|current version' <<<"$out"; then HTTPX="$c"; return 0; fi
  done
  return 1
}

tool_ok() {
  case "$1" in
    httpx)        find_httpx;;
    secretfinder) [[ -f "$SF_PY" ]];;
    *)            have "$1";;
  esac
}

install_tool() {
  case "$1" in
    katana|subfinder|httpx|urlfinder|waybackurls|assetfinder|mantra|jsecret)
      install_go || { err "Go install failed"; return 1; }
      GO111MODULE=on go install "$(go_mod "$1")" >/dev/null 2>&1;;
    waymore) pip_install waymore;;
    secretfinder)
      have git || pkg_install git
      mkdir -p "$BRUT_HOME"
      [[ -d "$BRUT_HOME/SecretFinder" && $FORCE -eq 1 ]] && rm -rf "$BRUT_HOME/SecretFinder"
      [[ -d "$BRUT_HOME/SecretFinder" ]] || git clone --depth 1 -q https://github.com/m4ll0k/SecretFinder.git "$BRUT_HOME/SecretFinder"
      pip_install -r "$BRUT_HOME/SecretFinder/requirements.txt" lxml_html_clean;;
    curl|git) pkg_install "$1";;
    python3)  pkg_install python3;;
  esac
}

ensure_tool() {
  local t="$1"
  [[ $FORCE -eq 0 ]] && tool_ok "$t" && return 0
  if [[ $NO_INSTALL -eq 1 ]]; then warn "$t missing (auto-install disabled)"; return 1; fi
  warn "$t not found - installing..."
  install_tool "$t"
  if tool_ok "$t"; then ok "$t installed"; return 0; fi
  err "could not install $t"; return 1
}

ALL_TOOLS="curl git python3 katana subfinder assetfinder httpx urlfinder waybackurls waymore mantra jsecret secretfinder"

check_tools() {
  printf '  %-14s %s\n' "TOOL" "STATUS"; printf '  %-14s %s\n' "----" "------"
  local t
  for t in $ALL_TOOLS; do
    if tool_ok "$t"; then printf '  %-14s %s✔ installed%s\n' "$t" "$GN" "$NC"
    else printf '  %-14s %s✘ missing%s\n' "$t" "$RD" "$NC"; fi
  done
  echo
}

install_deps() {
  local t
  for t in $ALL_TOOLS; do ensure_tool "$t"; done
  echo; check_tools
}

# ======================================================= ARG PARSING
ARGC=$#
need() { [[ $# -ge 2 && -n "$2" ]] || { err "option $1 needs a value"; exit 1; }; }
while [[ $# -gt 0 ]]; do
  case "$1" in
    -d|--domain)   need "$@"; DOMAIN="$2"; shift 2;;
    -u|--url)      need "$@"; JSURL="$2"; shift 2;;
    -l|--list)     need "$@"; JSLIST="$2"; shift 2;;
    -s|--subs)     SUBS=1; shift;;
    -m|--modules)  need "$@"; TOOLS="$2"; shift 2;;
    -o|--out)      need "$@"; OUTDIR="$2"; shift 2;;
    -t|--threads)  need "$@"; THREADS="$2"; shift 2;;
    -D|--depth)    need "$@"; DEPTH="$2"; shift 2;;
    -H|--header)   need "$@"; HEADERS+=("$2"); shift 2;;
    -p|--proxy)    need "$@"; PROXY="$2"; shift 2;;
    -x|--exclude-3p) EXCL=1; shift;;
    --no-crawl)    NO_CRAWL=1; shift;;
    --no-passive)  NO_PASSIVE=1; shift;;
    --fast)        FAST=1; shift;;
    --timeout)     need "$@"; TIMEOUT="$2"; shift 2;;
    --notify)      NOTIFY=1; shift;;
    --open)        OPEN=1; shift;;
    --no-install)  NO_INSTALL=1; shift;;
    -q|--quiet)    QUIET=1; shift;;
    --check)       ACTION="check"; shift;;
    --install-deps) ACTION="install"; shift;;
    --update)      ACTION="install"; FORCE=1; shift;;
    -v|--version)  echo "BrutJS v$VERSION"; exit 0;;
    -h|--help)     banner; usage; exit 0;;
    *) err "unknown option: $1  (use -h for help)"; exit 1;;
  esac
done

[[ "$THREADS" =~ ^[0-9]+$ && $THREADS -ge 1 ]] || { err "--threads must be a number"; exit 1; }

banner
if [[ $ARGC -eq 0 ]]; then quick_help; exit 0; fi
case "$ACTION" in
  check)   check_tools; exit 0;;
  install) install_deps; exit 0;;
esac

cnt=0; [[ -n "$DOMAIN" ]] && cnt=$((cnt+1)); [[ -n "$JSURL" ]] && cnt=$((cnt+1)); [[ -n "$JSLIST" ]] && cnt=$((cnt+1))
if [[ $cnt -ne 1 ]]; then err "choose exactly one input: -d, -u or -l"; printf '    %sUse -h to see details.%s\n' "$OR" "$NC"; exit 1; fi

for m in ${TOOLS//,/ }; do
  case "$m" in all|mantra|secretfinder|jsecret|builtin) ;; *) err "unknown module: $m"; exit 1;; esac
done
want() { [[ "$TOOLS" == "all" || ",$TOOLS," == *",$1,"* ]]; }

# ============================================================== SETUP
ensure_tool curl || { err "curl is required"; exit 1; }

DOMAIN="$(echo "$DOMAIN" | tr 'A-Z' 'a-z' | sed -E 's#^[a-z]+://##; s#/.*$##; s#:.*$##')"
if   [[ -n "$DOMAIN" ]]; then TARGET="$DOMAIN"
elif [[ -n "$JSURL"  ]]; then TARGET="$(echo "$JSURL" | awk -F/ '{print $3}' | sed 's/:.*//')"
else
  TARGET="$(grep -m1 -aoE 'https?://[^/[:space:]]+' "$JSLIST" 2>/dev/null | head -1 | sed -E 's#^https?://##; s#:.*$##')"
  [[ -z "$TARGET" ]] && TARGET="list"
fi

if [[ -n "$JSLIST" ]]; then
  [[ -r "$JSLIST" ]] || { err "cannot read $JSLIST"; exit 1; }
  JSLIST="$(cd "$(dirname "$JSLIST")" && pwd)/$(basename "$JSLIST")"
fi

TARGET="$(echo "$TARGET" | tr -c 'a-z0-9._\n-' '_')"
[[ "$TARGET" =~ ^\.*$ ]] && TARGET="unknown"   # "", "." or ".." would escape ~/report/<target>
[[ -z "$OUTDIR" ]] && OUTDIR="$HOME/report/$TARGET"
mkdir -p "$OUTDIR" || { err "cannot create $OUTDIR"; exit 1; }
cd "$OUTDIR" || exit 1
# keep earlier results of the same target: move them into old_<time>/
# only in the default ~/report/<target> or a directory BrutJS created (marker file) - never move unrelated user files
MARKER=".brutjs-output"
if [[ -n "$(find . -mindepth 1 -maxdepth 1 ! -name 'old_*' -print -quit)" ]]; then
  [[ -f "$MARKER" || "$OUTDIR" == "$HOME/report/$TARGET" ]] || { err "$OUTDIR is not empty and was not created by BrutJS - choose a new or empty directory with -o"; exit 1; }
  OLD="old_$(date +%Y%m%d_%H%M%S)"; mkdir -p "$OLD"
  find . -mindepth 1 -maxdepth 1 ! -name 'old_*' ! -name "$OLD" -exec mv {} "$OLD"/ \;
  log "Previous results moved to $OLD/"
fi
: > "$MARKER" || { err "cannot write to $OUTDIR"; exit 1; }
OUTABS="$(pwd)"
JSDIR="$OUTABS/jsfiles"; mkdir -p "$JSDIR"
TMP="$(mktemp -d)"; mkdir -p "$TMP/sf" "$TMP/js"
HDRFILE="$TMP/headers.txt"   # may hold session cookies: private temp dir, removed on exit
{ echo "Accept: */*"; for h in "${HEADERS[@]}"; do echo "$h"; done; } > "$HDRFILE"

KAT_ARGS=(); HX_ARGS=()
for h in "${HEADERS[@]}"; do KAT_ARGS+=(-H "$h"); HX_ARGS+=(-H "$h"); done
[[ -n "$PROXY" ]] && { KAT_ARGS+=(-proxy "$PROXY"); HX_ARGS+=(-http-proxy "$PROXY"); }

cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT
trap 'echo; warn "interrupted"; kill $(jobs -p) 2>/dev/null; exit 130' INT TERM

SECONDS=0
log "Target   : ${BD}${TARGET}${NC}"
log "Output   : $OUTABS"
log "Workers  : $THREADS  |  Subdomains: $([[ $SUBS -eq 1 ]] && echo on || echo off)  |  Modules: $TOOLS"

wait_spin() {
  local msg="$1" i=0 fr='|/-\'
  if [[ $COLOR -eq 1 ]]; then
    while [[ -n "$(jobs -rp)" ]]; do
      printf '\r%s%s%s %s %s(%ss)%s' "$OR" "${fr:i:1}" "$NC" "$msg" "$DM" "$SECONDS" "$NC"
      i=$(( (i+1) % 4 )); sleep 0.15
    done
    printf '\r\033[K'
  fi
  wait
}

# ============================================== PHASE 1 - COLLECTION
: > all_urls.txt
LIVE=0

if [[ -n "$JSURL" ]]; then
  echo "$JSURL" > js_candidates.txt
elif [[ -n "$JSLIST" ]]; then
  grep -aE . "$JSLIST" | sort -u > js_candidates.txt
else
  LIVE=1
  step "Targets"
  : > hosts.txt
  ensure_tool httpx >/dev/null 2>&1; find_httpx

  if [[ $SUBS -eq 1 ]]; then
    ensure_tool subfinder;   ensure_tool assetfinder
    log "Enumerating subdomains..."
    ( have subfinder   && subfinder -d "$DOMAIN" -silent        > subs_a.txt 2>/dev/null ) &
    ( have assetfinder && assetfinder --subs-only "$DOMAIN"     > subs_b.txt 2>/dev/null ) &
    wait_spin "subfinder + assetfinder"
    { cat subs_a.txt subs_b.txt 2>/dev/null; echo "$DOMAIN"; } | tr 'A-Z' 'a-z' \
      | grep -E "(^|\.)${DOMAIN//./\\.}$" | sort -u > subdomains.txt
    rm -f subs_a.txt subs_b.txt
    ok "Subdomains: $(wc -l < subdomains.txt)"
    if [[ -n "$HTTPX" ]]; then
      log "Probing live hosts..."
      "$HTTPX" -l subdomains.txt -silent -threads "$THREADS" "${HX_ARGS[@]}" > hosts.txt 2>/dev/null
    else
      warn "httpx unavailable - assuming https"; sed 's#^#https://#' subdomains.txt > hosts.txt
    fi
  else
    printf 'https://%s\nhttps://www.%s\n' "$DOMAIN" "$DOMAIN" > hosts.txt
    if [[ -n "$HTTPX" ]]; then
      "$HTTPX" -l hosts.txt -silent "${HX_ARGS[@]}" > hosts_live.txt 2>/dev/null
      [[ -s hosts_live.txt ]] && mv hosts_live.txt hosts.txt || rm -f hosts_live.txt
    fi
  fi
  ok "Hosts to crawl: $(wc -l < hosts.txt)"

  step "Collecting URLs (parallel)"
  if [[ $NO_CRAWL -eq 0 ]] && ensure_tool katana; then
    katana -list hosts.txt -d "$DEPTH" -jc -aff -fx -c "$THREADS" -s depth-first   -silent "${KAT_ARGS[@]}" -o katana_depth.txt   >/dev/null 2>&1 &
    katana -list hosts.txt -d "$DEPTH" -jc -aff -fx -c "$THREADS" -s breadth-first -silent "${KAT_ARGS[@]}" -o katana_breadth.txt >/dev/null 2>&1 &
  fi
  if [[ $NO_PASSIVE -eq 0 ]]; then
    ensure_tool urlfinder   && ( urlfinder -d "$DOMAIN" -all -silent > urlfinder.txt 2>/dev/null ) &
    ensure_tool waymore     && ( waymore -i "$DOMAIN" -mode U -oU waymore.txt >/dev/null 2>&1 ) &
    if ensure_tool waybackurls; then
      if [[ $SUBS -eq 1 ]]; then ( echo "$DOMAIN" | waybackurls > wayback.txt 2>/dev/null ) &
      else ( echo "$DOMAIN" | waybackurls -no-subs > wayback.txt 2>/dev/null ) & fi
    fi
  fi
  wait_spin "katana + urlfinder + waymore + waybackurls"
  cat katana_depth.txt katana_breadth.txt urlfinder.txt waymore.txt wayback.txt 2>/dev/null >> all_urls.txt
  ok "Raw URLs: $(sort -u all_urls.txt | wc -l)"

  sort -u all_urls.txt | grep -aE "$JS_RE" | sed 's/#.*$//' \
    | awk -F/ -v d="$DOMAIN" -v subs="$SUBS" '{
        h=$3; sub(/:.*/,"",h); h=tolower(h)
        if (h==d || h=="www."d || (subs==1 && length(h)>length(d) && substr(h,length(h)-length(d))=="."d)) print
      }' | sort -u > js_candidates.txt
fi

[[ $EXCL -eq 1 ]] && { grep -aviE "$EXCL_RE" js_candidates.txt > js_tmp.txt; mv js_tmp.txt js_candidates.txt; }
ok "JS candidates: $(wc -l < js_candidates.txt)"

if [[ $LIVE -eq 1 && -n "$HTTPX" && -s js_candidates.txt ]]; then
  log "Filtering live JS (HTTP 200)..."
  "$HTTPX" -l js_candidates.txt -mc 200 -silent -threads "$THREADS" "${HX_ARGS[@]}" 2>/dev/null | sort -u > final_js.txt
else
  cp js_candidates.txt final_js.txt
fi
TOTAL=$(wc -l < final_js.txt)
ok "Final JS files: ${BD}${TOTAL}${NC}"
if [[ $TOTAL -eq 0 ]]; then warn "No JS files found."; exit 0; fi

# ========================================== PHASE 3 - DOWNLOAD/DEDUPE
dl_one() {
  local u="$1" h f
  h=$(printf '%s' "$u" | md5sum | cut -c1-16); f="$JSDIR/$h.js"
  if curl -fsSL -m "$TIMEOUT" -A "$UA" -H @"$HDRFILE" ${PROXY:+-x "$PROXY"} "$u" -o "$f" 2>/dev/null && [[ -s "$f" ]]; then
    printf '%s\t%s\n' "$h" "$u"
  else rm -f "$f"; fi
}
sm_one() {
  local u="$1" m r code ct
  m="${u%%\?*}.map"
  r=$(curl -s -o /dev/null -m "$TIMEOUT" -A "$UA" -H @"$HDRFILE" ${PROXY:+-x "$PROXY"} -w '%{http_code} %{content_type}' "$m")
  code="${r%% *}"; ct="${r#* }"
  [[ "$code" == "200" && "$ct" != *html* ]] && echo "$m"
}
scan_sf() {
  local u="$1" h o
  h=$(printf '%s' "$u" | md5sum | cut -c1-12)
  o=$(python3 "$SF_PY" -i "$u" -o cli 2>/dev/null)
  [[ -n "$o" ]] && { echo "### $u"; echo "$o"; } > "$TMP/sf/$h.txt"
}
scan_js() {
  local u="$1" h o
  h=$(printf '%s' "$u" | md5sum | cut -c1-12)
  o=$(echo "$u" | jsecret 2>/dev/null)
  [[ -n "$o" ]] && { echo "### $u"; echo "$o"; } > "$TMP/js/$h.txt"
}
export -f dl_one sm_one scan_sf scan_js
export JSDIR TIMEOUT UA HDRFILE PROXY SF_PY TMP

strip_ansi() { sed -E 's/\x1b\[[0-9;]*[A-Za-z]//g'; }

if [[ $FAST -eq 1 ]]; then
  cp final_js.txt unique_js.txt
else
  step "Downloading + de-duplicating by content"
  tr '\n' '\0' < final_js.txt | xargs -0 -n1 -P "$THREADS" bash -c 'dl_one "$1"' _ > index.tsv &
  wait_spin "downloading $TOTAL files"
  DLN=$(wc -l < index.tsv)
  find "$JSDIR" -name '*.js' -exec md5sum {} + 2>/dev/null \
    | awk '{c=$1; f=$2; sub(".*/","",f); sub(/\.js$/,"",f); if(!(c in s)){s[c]=1; print f}}' > unique_ids.txt
  awk -F'\t' 'NR==FNR{u[$1]=1;next} ($1 in u){print $2}' unique_ids.txt index.tsv | sort -u > unique_js.txt
  UNI=$(wc -l < unique_js.txt)
  ok "Downloaded: $DLN  |  Unique by content: $UNI  |  Duplicates removed: $((DLN-UNI))"
  [[ $UNI -eq 0 ]] && cp final_js.txt unique_js.txt
fi

# ========================================== PHASE 4 - BUILT-IN ANALYSIS
: > builtin_secrets.txt; : > endpoints.txt; : > api_endpoints.txt; : > sourcemaps.txt

if [[ $FAST -eq 0 ]] && [[ -s unique_ids.txt ]]; then
  step "Built-in analysis (secrets, endpoints, source maps)"
  sed "s#^#$JSDIR/#; s#\$#.js#" unique_ids.txt | tr '\n' '\0' > "$TMP/files.null"

  if want builtin; then
    PATTERNS=(
      "AWS Access Key@@AKIA[0-9A-Z]{16}"
      "Google API Key@@AIza[0-9A-Za-z_-]{35}"
      "Slack Token@@xox[baprs]-[0-9A-Za-z-]{10,48}"
      "GitHub Token@@gh[pousr]_[A-Za-z0-9]{36,}"
      "Stripe Live Secret@@sk_live_[0-9a-zA-Z]{24,}"
      "Stripe Live Publishable@@pk_live_[0-9a-zA-Z]{24,}"
      "JWT@@eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}"
      "Private Key@@-----BEGIN (RSA |EC |DSA |OPENSSH )?PRIVATE KEY-----"
      "Telegram Bot Token@@[0-9]{8,10}:AA[A-Za-z0-9_-]{33}"
      "SendGrid Key@@SG\.[A-Za-z0-9_-]{22}\.[A-Za-z0-9_-]{43}"
      "Twilio SID@@AC[a-f0-9]{32}"
      "Mailgun Key@@key-[0-9a-zA-Z]{32}"
      "Firebase DB@@[a-z0-9-]+\.firebaseio\.com"
      "S3 Bucket@@[a-z0-9.-]+\.s3[.-][a-z0-9-]*\.?amazonaws\.com"
      "Basic Auth in URL@@https?://[A-Za-z0-9._-]+:[^@/ \"']{3,}@[A-Za-z0-9.-]+"
      "Generic secret (review)@@(api[_-]?key|apikey|secret|client[_-]?secret|access[_-]?token|auth[_-]?token|passwd|password)[\"' ]*[:=][\"' ]*[\"'][A-Za-z0-9_/+=.-]{12,}[\"']"
    )
    for p in "${PATTERNS[@]}"; do
      label="${p%%@@*}"; re="${p#*@@}"; fl="-HoE"; [[ "$label" == Generic* ]] && fl="-HoEi"
      xargs -0 grep -a $fl -- "$re" < "$TMP/files.null" 2>/dev/null | sort -u \
        | awk -v L="$label" -v IDX="index.tsv" 'BEGIN{while((getline line < IDX)>0){split(line,a,"\t"); u[a[1]]=a[2]}}
            {i=index($0,":"); f=substr($0,1,i-1); m=substr($0,i+1); n=f; sub(".*/","",n); sub(/\.js$/,"",n);
             if(length(m)>200) m=substr(m,1,200)"..."; print "[" L "] " u[n] " :: " m}' >> builtin_secrets.txt
    done
    ok "Built-in secret patterns: $(wc -l < builtin_secrets.txt) hits"

    SQ="'"; DQ='"'; BT='`'
    EP_RE="[${DQ}${SQ}${BT}](/[A-Za-z0-9_./?=&%{}:-]{2,}|https?://[A-Za-z0-9_./?=&%{}:#@+~-]{4,})[${DQ}${SQ}${BT}]"
    xargs -0 grep -aohE -- "$EP_RE" < "$TMP/files.null" 2>/dev/null | tr -d "${DQ}${SQ}${BT}" \
      | grep -vE 'w3\.org|schema\.org|^/[0-9]+$|^//$' | sort -u > endpoints.txt
    grep -iE '/(api|v[0-9]+|graphql|admin|internal|auth|oauth|login|token|user|upload|debug|config|backup)' endpoints.txt > api_endpoints.txt
    ok "Endpoints: $(wc -l < endpoints.txt)  (interesting: $(wc -l < api_endpoints.txt))"
  fi

  tr '\n' '\0' < final_js.txt | xargs -0 -n1 -P "$THREADS" bash -c 'sm_one "$1"' _ 2>/dev/null | sort -u > sourcemaps.txt &
  wait_spin "probing source maps"
  [[ -s sourcemaps.txt ]] && warn "Exposed source maps: $(wc -l < sourcemaps.txt)" || ok "No exposed source maps"
fi

# ============================================ PHASE 5 - EXTERNAL SCANNERS
: > mantra_results.txt; : > secretfinder_results.txt; : > jsecret_results.txt
if want mantra || want secretfinder || want jsecret; then
step "Secret scanners"

if want mantra && ensure_tool mantra; then
  ( cat unique_js.txt | mantra 2>/dev/null | strip_ansi > mantra_results.txt ) &
fi
if want secretfinder && ensure_tool secretfinder; then
  ( tr '\n' '\0' < unique_js.txt | xargs -0 -n1 -P "$THREADS" bash -c 'scan_sf "$1"' _ ) &
fi
if want jsecret && ensure_tool jsecret; then
  ( tr '\n' '\0' < unique_js.txt | xargs -0 -n1 -P "$THREADS" bash -c 'scan_js "$1"' _ ) &
fi
wait_spin "mantra / SecretFinder / jsecret running"
find "$TMP/sf" -type f -exec cat {} + 2>/dev/null | strip_ansi > secretfinder_results.txt
find "$TMP/js" -type f -exec cat {} + 2>/dev/null | strip_ansi > jsecret_results.txt
fi

# ====================================================== HTML REPORT
gen_html() {
  have python3 || { warn "python3 missing - HTML report skipped"; return 1; }
  python3 - "$OUTABS" "$TARGET" "$VERSION" "$SECONDS" "$TOOLS" <<'PYGEN'
#!/usr/bin/env python3
# BrutJS HTML report generator (self-contained, no external requests)
import sys, os, re, json, datetime
from collections import Counter

out_dir = sys.argv[1]
target  = sys.argv[2] if len(sys.argv) > 2 else "target"
version = sys.argv[3] if len(sys.argv) > 3 else ""
secs    = sys.argv[4] if len(sys.argv) > 4 else "0"
modules = sys.argv[5] if len(sys.argv) > 5 else "all"

def rd(name):
    try:
        with open(os.path.join(out_dir, name), "r", errors="replace") as f:
            return [l.rstrip("\n") for l in f if l.strip()]
    except OSError:
        return []

def sev(label):
    l = label.lower()
    if "publishable" in l: return "low"
    if any(k in l for k in ("aws", "private key", "stripe live secret", "github", "slack",
                            "telegram", "sendgrid", "twilio", "mailgun", "basic auth")):
        return "high"
    if any(k in l for k in ("jwt", "google", "firebase", "s3")): return "medium"
    return "low"

secrets = []
for l in rd("builtin_secrets.txt"):
    m = re.match(r"^\[(.+?)\] (\S+) :: (.*)$", l)
    if m:
        secrets.append({"type": m.group(1), "url": m.group(2), "value": m.group(3), "sev": sev(m.group(1))})
order = {"high": 0, "medium": 1, "low": 2}
secrets.sort(key=lambda s: (order[s["sev"]], s["type"], s["url"]))

def blocks(name):
    res, cur = [], None
    for l in rd(name):
        if l.startswith("### "):
            cur = {"url": l[4:], "lines": []}; res.append(cur)
        elif cur is not None:
            cur["lines"].append(l)
    return res

mantra = []
for l in rd("mantra_results.txt"):
    m = re.search(r"https?://\S+", l)
    mantra.append({"line": l, "url": m.group(0) if m else ""})

files   = rd("final_js.txt")
unique  = set(rd("unique_js.txt"))
score   = Counter()
for s in secrets: score[s["url"]] += 1
for m in mantra:
    if m["url"]: score[m["url"]] += 1
filerows = [{"url": u, "n": score.get(u, 0), "dup": (len(unique) > 0 and u not in unique)} for u in files]
filerows.sort(key=lambda r: (-r["n"], r["url"]))

hosts = rd("hosts.txt")
live  = {re.sub(r"^https?://", "", h).split("/")[0].split(":")[0].lower() for h in hosts}
subs  = [{"v": s, "live": s.lower() in live} for s in rd("subdomains.txt")]

data = {
    "meta": {
        "target": target, "version": version, "seconds": secs, "modules": modules,
        "date": datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"), "dir": os.path.abspath(out_dir),
        "unique": len(unique) if unique else len(files),
    },
    "secrets": secrets,
    "endpoints": rd("endpoints.txt"),
    "interesting": rd("api_endpoints.txt"),
    "files": filerows,
    "maps": rd("sourcemaps.txt"),
    "subs": subs,
    "mantra": mantra,
    "sf": blocks("secretfinder_results.txt"),
    "jsecret": blocks("jsecret_results.txt"),
}

blob = json.dumps(data, ensure_ascii=False).replace("</", "<\\/").replace("<!--", "<\\!--")

TEMPLATE = r'''<!DOCTYPE html>
<html lang="en" data-theme="dark">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>BrutJS Report</title>
<style>
:root{--bg:#0a0a0c;--panel:#131317;--panel2:#1a1a20;--line:#25252d;--text:#ececf1;--muted:#8d8d99;
--accent:#ff7a1a;--accent2:#ff3d1f;--high:#ff4d4d;--medium:#ffb020;--low:#4da3ff;--ok:#2fd27a;
--shadow:0 6px 24px rgba(0,0,0,.35);--code:#0e0e12}
[data-theme=light]{--bg:#f5f5f7;--panel:#ffffff;--panel2:#f0f0f3;--line:#dcdce3;--text:#18181c;--muted:#6a6a76;
--shadow:0 6px 24px rgba(0,0,0,.08);--code:#f3f3f6}
*{box-sizing:border-box}html{scroll-behavior:smooth}
body{margin:0;background:var(--bg);color:var(--text);font:14px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Inter,Helvetica,Arial,sans-serif}
code,pre,.mono{font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,"Liberation Mono",monospace}
a{color:var(--low);text-decoration:none}a:hover{text-decoration:underline}
button{font:inherit;color:inherit;cursor:pointer}
.top{position:sticky;top:0;z-index:20;background:color-mix(in srgb,var(--bg) 88%,transparent);backdrop-filter:blur(10px);border-bottom:1px solid var(--line)}
.top-in{max-width:1280px;margin:0 auto;padding:12px 20px;display:flex;gap:16px;align-items:center;flex-wrap:wrap}
.brand{display:flex;align-items:center;gap:10px;font-weight:700;letter-spacing:.3px}
.brand svg{width:26px;height:26px}
.brand small{display:block;font-weight:500;color:var(--muted);font-size:11px;letter-spacing:1.5px;text-transform:uppercase}
.grow{flex:1}
.search{position:relative;min-width:240px;flex:1;max-width:460px}
.search input{width:100%;padding:9px 40px 9px 12px;border-radius:10px;border:1px solid var(--line);background:var(--panel);color:var(--text);outline:none}
.search input:focus{border-color:var(--accent);box-shadow:0 0 0 3px rgba(255,122,26,.18)}
.search input:disabled{opacity:.45}
.search kbd{position:absolute;right:10px;top:8px;border:1px solid var(--line);border-radius:5px;padding:0 6px;color:var(--muted);font-size:12px}
.iconbtn{border:1px solid var(--line);background:var(--panel);border-radius:10px;padding:8px 12px}
.iconbtn:hover{border-color:var(--accent)}
.tabs{max-width:1280px;margin:0 auto;padding:0 20px;display:flex;gap:4px;overflow-x:auto}
.tab{border:0;background:none;padding:11px 14px;color:var(--muted);border-bottom:2px solid transparent;white-space:nowrap;font-weight:600}
.tab:hover{color:var(--text)}
.tab.on{color:var(--text);border-color:var(--accent)}
.tab .n{margin-left:6px;font-size:11px;background:var(--panel2);border:1px solid var(--line);padding:1px 7px;border-radius:99px;color:var(--muted)}
.tab.on .n{background:linear-gradient(135deg,var(--accent),var(--accent2));color:#fff;border-color:transparent}
main{max-width:1280px;margin:0 auto;padding:22px 20px 60px}
.hero{display:flex;gap:18px;align-items:flex-end;justify-content:space-between;flex-wrap:wrap;margin-bottom:18px}
.hero h1{margin:0;font-size:26px;letter-spacing:.2px}
.hero h1 span{background:linear-gradient(90deg,var(--accent),var(--accent2));-webkit-background-clip:text;background-clip:text;color:transparent}
.hero p{margin:4px 0 0;color:var(--muted)}
.grid{display:grid;gap:14px}
.stats{grid-template-columns:repeat(auto-fit,minmax(160px,1fr));margin-bottom:16px}
.card{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:16px;box-shadow:var(--shadow)}
.stat{cursor:pointer;transition:.15s;position:relative;overflow:hidden}
.stat:hover{transform:translateY(-2px);border-color:var(--accent)}
.stat .v{font-size:30px;font-weight:800;line-height:1.1}
.stat .l{color:var(--muted);font-size:12px;text-transform:uppercase;letter-spacing:1px;margin-top:4px}
.stat.hot .v{color:var(--high)}
.stat::after{content:"";position:absolute;inset:auto 0 0 0;height:3px;background:linear-gradient(90deg,var(--accent),var(--accent2));opacity:.7}
.two{grid-template-columns:1fr 1fr}@media(max-width:860px){.two{grid-template-columns:1fr}}
h2{font-size:13px;margin:0 0 12px;color:var(--muted);text-transform:uppercase;letter-spacing:1.4px}
.alert{display:flex;gap:12px;align-items:flex-start;border-radius:12px;padding:12px 14px;margin-bottom:12px;border:1px solid}
.alert b{display:block}
.alert.high{background:rgba(255,77,77,.09);border-color:rgba(255,77,77,.4)}
.alert.medium{background:rgba(255,176,32,.09);border-color:rgba(255,176,32,.4)}
.alert.ok{background:rgba(47,210,122,.09);border-color:rgba(47,210,122,.4)}
.donutwrap{display:flex;gap:22px;align-items:center;flex-wrap:wrap}
.donut{width:150px;height:150px;border-radius:50%;display:grid;place-items:center;flex:none}
.donut div{width:98px;height:98px;border-radius:50%;background:var(--panel);display:grid;place-items:center;text-align:center;line-height:1.1}
.donut b{font-size:26px;display:block}.donut span{font-size:11px;color:var(--muted)}
.legend div{display:flex;align-items:center;gap:8px;margin:6px 0}
.dot{width:10px;height:10px;border-radius:50%;display:inline-block}
.bar{margin:9px 0}.bar .row{display:flex;justify-content:space-between;gap:10px;font-size:13px}
.bar .track{height:7px;background:var(--panel2);border-radius:99px;overflow:hidden;margin-top:4px}
.bar .fill{height:100%;background:linear-gradient(90deg,var(--accent),var(--accent2));border-radius:99px}
.toolbar{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin-bottom:14px}
.chip{border:1px solid var(--line);background:var(--panel);border-radius:99px;padding:5px 13px;font-size:13px;color:var(--muted)}
.chip:hover{border-color:var(--accent);color:var(--text)}
.chip.on{background:linear-gradient(135deg,var(--accent),var(--accent2));color:#fff;border-color:transparent}
select{background:var(--panel);color:var(--text);border:1px solid var(--line);border-radius:10px;padding:6px 10px}
.btn{border:1px solid var(--line);background:var(--panel2);border-radius:9px;padding:5px 11px;font-size:12px}
.btn:hover{border-color:var(--accent)}
.btn.primary{background:linear-gradient(135deg,var(--accent),var(--accent2));color:#fff;border-color:transparent}
.count{color:var(--muted);margin-left:auto;font-size:13px}
.item{background:var(--panel);border:1px solid var(--line);border-radius:12px;padding:12px 14px;margin-bottom:8px;display:flex;gap:12px;align-items:flex-start}
.item:hover{border-color:#3a3a45}
.item .body{flex:1;min-width:0}
.item .url{color:var(--muted);font-size:12px;word-break:break-all;margin-top:2px}
.val{display:block;margin-top:8px;background:var(--code);border:1px solid var(--line);border-radius:8px;padding:8px 10px;font-size:12.5px;word-break:break-all;white-space:pre-wrap}
.badge{display:inline-block;font-size:11px;font-weight:700;letter-spacing:.6px;text-transform:uppercase;padding:2px 9px;border-radius:99px;border:1px solid;white-space:nowrap}
.badge.high{color:var(--high);background:rgba(255,77,77,.12);border-color:rgba(255,77,77,.4)}
.badge.medium{color:var(--medium);background:rgba(255,176,32,.12);border-color:rgba(255,176,32,.4)}
.badge.low{color:var(--low);background:rgba(77,163,255,.12);border-color:rgba(77,163,255,.4)}
.badge.ok{color:var(--ok);background:rgba(47,210,122,.12);border-color:rgba(47,210,122,.4)}
.badge.dup{color:var(--muted);background:var(--panel2);border-color:var(--line)}
.tag{font-size:11px;color:var(--accent);border:1px solid rgba(255,122,26,.4);border-radius:6px;padding:0 6px;margin-left:6px}
.actions{display:flex;gap:6px;flex:none}
.empty{text-align:center;color:var(--muted);padding:50px 10px;border:1px dashed var(--line);border-radius:14px}
details{background:var(--panel);border:1px solid var(--line);border-radius:12px;margin-bottom:8px}
summary{cursor:pointer;padding:11px 14px;font-weight:600;word-break:break-all}
details pre{margin:0;padding:12px 14px;border-top:1px solid var(--line);background:var(--code);overflow:auto;max-height:320px;font-size:12px;border-radius:0 0 12px 12px;white-space:pre-wrap;word-break:break-all}
table{width:100%;border-collapse:collapse}th,td{text-align:left;padding:9px 10px;border-bottom:1px solid var(--line);font-size:13px;vertical-align:top}
th{color:var(--muted);font-size:11px;text-transform:uppercase;letter-spacing:1px}
.kv{display:grid;grid-template-columns:130px 1fr;gap:6px 12px;font-size:13px}.kv span:nth-child(odd){color:var(--muted)}
.check{margin:0;padding-left:18px;color:var(--muted)}.check li{margin:5px 0}.check b{color:var(--text)}
#toast{position:fixed;bottom:22px;left:50%;transform:translate(-50%,20px);background:var(--panel2);border:1px solid var(--accent);padding:8px 16px;border-radius:10px;opacity:0;transition:.2s;pointer-events:none;z-index:50}
#toast.on{opacity:1;transform:translate(-50%,0)}
footer{max-width:1280px;margin:0 auto;padding:0 20px 40px;color:var(--muted);font-size:12px;text-align:center}
@media print{.top,.toolbar,.actions,#toast{display:none!important}body{background:#fff;color:#000}.card,.item,details{box-shadow:none}}
</style>
</head>
<body>
<header class="top">
  <div class="top-in">
    <div class="brand">
      <svg viewBox="0 0 24 24" aria-hidden="true"><defs><linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ffb347"/><stop offset="1" stop-color="#ff3d1f"/></linearGradient></defs><path fill="url(#bg)" d="M13 2 4 14h6l-1 8 9-12h-6z"/></svg>
      <div>BrutJS<small>Brut Security · Think Offensive</small></div>
    </div>
    <div class="search"><input id="q" type="search" placeholder="Search in current tab…" autocomplete="off"><kbd>/</kbd></div>
    <div class="grow"></div>
    <button class="iconbtn" id="theme" title="Toggle light / dark theme">Theme</button>
  </div>
  <nav class="tabs" id="tabs"></nav>
</header>
<main id="view"></main>
<footer>Generated by BrutJS <span id="fv"></span> · Brut Security · brutsecurity.com — verify every finding manually. Test only in-scope targets.</footer>
<div id="toast"></div>
<script id="data" type="application/json">/*DATA*/</script>
<script>
(function(){
"use strict";
var D = JSON.parse(document.getElementById("data").textContent);
var S = {tab:"overview", q:"", sev:"all", type:"all", epf:"all", ff:"all", reveal:false, scn:"mantra"};

function $(s,r){return (r||document).querySelector(s);}
function el(t,c,txt){var e=document.createElement(t); if(c) e.className=c; if(txt!==undefined) e.textContent=txt; return e;}
function safeUrl(u){return /^https?:\/\//i.test(u) ? u : null;}
function toast(m){var t=$("#toast"); t.textContent=m; t.classList.add("on"); clearTimeout(toast.h); toast.h=setTimeout(function(){t.classList.remove("on");},1400);}
function copy(text){
  function done(){toast("Copied to clipboard");}
  if(navigator.clipboard && window.isSecureContext){navigator.clipboard.writeText(text).then(done,fallback);} else fallback();
  function fallback(){var a=document.createElement("textarea"); a.value=text; a.style.position="fixed"; a.style.opacity="0"; document.body.appendChild(a); a.select(); try{document.execCommand("copy"); done();}catch(e){toast("Copy failed");} a.remove();}
}
function mask(v){ if(v.length<=8) return "•".repeat(v.length); return v.slice(0,4)+"•".repeat(Math.min(v.length-8,24))+v.slice(-4); }
function matchQ(s){ return !S.q || s.toLowerCase().indexOf(S.q.toLowerCase())>-1; }
function csv(name, header, rows){
  function q(x){return '"'+String(x).replace(/"/g,'""')+'"';}
  var txt=[header].concat(rows).map(function(r){return r.map(q).join(",");}).join("\n");
  var a=document.createElement("a"); a.href=URL.createObjectURL(new Blob([txt],{type:"text/csv"}));
  a.download="brutjs-"+D.meta.target+"-"+name+".csv"; document.body.appendChild(a); a.click(); a.remove();
}
function chips(list, cur, on){
  var w=el("div"); w.style.display="contents";
  list.forEach(function(o){var b=el("button","chip"+(cur===o.id?" on":""),o.label); b.onclick=function(){on(o.id);}; w.appendChild(b);});
  return w;
}
function pager(box, items, mk, step){
  step=step||150; var shown=0, wrap=el("div"), more=el("button","btn primary");
  more.style.margin="10px auto"; more.style.display="none";
  function next(){items.slice(shown,shown+step).forEach(function(i){wrap.appendChild(mk(i));}); shown=Math.min(items.length,shown+step);
    more.style.display=shown<items.length?"block":"none"; more.textContent="Show more ("+(items.length-shown)+" left)";}
  more.onclick=next; box.appendChild(wrap); box.appendChild(more); next();
}
function empty(box,msg){box.appendChild(el("div","empty",msg));}
function link(u){var a=el("a","",u); var s=safeUrl(u); if(s){a.href=s; a.target="_blank"; a.rel="noopener noreferrer";} return a;}

var SEVCOL={high:"var(--high)",medium:"var(--medium)",low:"var(--low)"};
function sevCounts(){var c={high:0,medium:0,low:0}; D.secrets.forEach(function(s){c[s.sev]++;}); return c;}

var TABS=[
 {id:"overview",label:"Overview"},
 {id:"secrets",label:"Secrets",n:function(){return D.secrets.length;}},
 {id:"endpoints",label:"Endpoints",n:function(){return D.endpoints.length;}},
 {id:"files",label:"JS Files",n:function(){return D.files.length;}},
 {id:"maps",label:"Source Maps",n:function(){return D.maps.length;}},
 {id:"subs",label:"Subdomains",n:function(){return D.subs.length;},hide:function(){return D.subs.length===0;}},
 {id:"scanners",label:"Scanner Output",n:function(){return D.mantra.length+D.sf.length+D.jsecret.length;}}
];

function renderTabs(){
  var nav=$("#tabs"); nav.textContent="";
  TABS.forEach(function(t){
    if(t.hide && t.hide()) return;
    var b=el("button","tab"+(S.tab===t.id?" on":""),t.label);
    if(t.n){b.appendChild(el("span","n",String(t.n())));}
    b.onclick=function(){S.tab=t.id; S.q=""; $("#q").value=""; render(); window.scrollTo(0,0);};
    nav.appendChild(b);
  });
}

/* ---------------------------------------------------------- overview */
function vOverview(v){
  var c=sevCounts(), tot=D.secrets.length;
  var hero=el("div","hero"), h=el("div"); var h1=el("h1"); h1.appendChild(document.createTextNode("JS Recon Report · ")); h1.appendChild(el("span","",D.meta.target)); h.appendChild(h1);
  h.appendChild(el("p","","Scan completed "+D.meta.date+" in "+D.meta.seconds+"s")); hero.appendChild(h);
  var ex=el("div"); var b=el("button","btn primary","Export all secrets (CSV)");
  b.onclick=function(){csv("secrets",["severity","type","url","value"],D.secrets.map(function(s){return [s.sev,s.type,s.url,s.value];}));}; ex.appendChild(b); hero.appendChild(ex);
  v.appendChild(hero);

  if(c.high>0){var a=el("div","alert high"); a.innerHTML=""; var d=el("div"); d.appendChild(el("b","",c.high+" high-severity finding"+(c.high>1?"s":"")+" detected")); d.appendChild(el("span","","Keys / tokens that may grant access. Validate each one before reporting.")); a.appendChild(d); a.style.cursor="pointer"; a.onclick=function(){S.tab="secrets"; S.sev="high"; render();}; v.appendChild(a);}
  if(D.maps.length>0){var m=el("div","alert medium"); var d2=el("div"); d2.appendChild(el("b","",D.maps.length+" exposed source map"+(D.maps.length>1?"s":""))); d2.appendChild(el("span","","Source maps can reveal original source code, comments and hidden endpoints.")); m.appendChild(d2); m.style.cursor="pointer"; m.onclick=function(){S.tab="maps"; render();}; v.appendChild(m);}
  if(tot===0 && D.maps.length===0){var o=el("div","alert ok"); var d3=el("div"); d3.appendChild(el("b","","No built-in secret patterns matched")); d3.appendChild(el("span","","Check the scanner output and endpoints tabs for manual leads.")); o.appendChild(d3); v.appendChild(o);}

  var stats=el("div","grid stats"); v.appendChild(stats);
  [["JS files",D.files.length,"files",false],["Unique (by content)",D.meta.unique,"files",false],["Secrets",tot,"secrets",c.high>0],["Endpoints",D.endpoints.length,"endpoints",false],["Interesting endpoints",D.interesting.length,"endpoints",false],["Source maps",D.maps.length,"maps",D.maps.length>0],["Subdomains",D.subs.length,"subs",false]].forEach(function(s){
    if(s[2]==="subs" && !D.subs.length) return;
    var k=el("div","card stat"+(s[3]?" hot":"")); k.appendChild(el("div","v",String(s[1]))); k.appendChild(el("div","l",s[0]));
    k.onclick=function(){S.tab=s[2]; S.q=""; render();}; stats.appendChild(k);});

  var row=el("div","grid two"); v.appendChild(row);
  var c1=el("div","card"); c1.appendChild(el("h2","","Findings by severity")); var dw=el("div","donutwrap"); c1.appendChild(dw);
  var dn=el("div","donut"); var inner=el("div"); inner.appendChild(el("b","",String(tot))); inner.appendChild(el("span","","findings")); dn.appendChild(inner);
  if(tot>0){var p1=c.high/tot*100, p2=p1+c.medium/tot*100; dn.style.background="conic-gradient(var(--high) 0 "+p1+"%,var(--medium) "+p1+"% "+p2+"%,var(--low) "+p2+"% 100%)";}
  else dn.style.background="var(--panel2)";
  dw.appendChild(dn);
  var lg=el("div","legend"); ["high","medium","low"].forEach(function(k){var r=el("div"); var d=el("span","dot"); d.style.background=SEVCOL[k]; r.appendChild(d); r.appendChild(document.createTextNode(k[0].toUpperCase()+k.slice(1)+" — "+c[k])); r.style.cursor="pointer"; r.onclick=function(){S.tab="secrets"; S.sev=k; render();}; lg.appendChild(r);}); dw.appendChild(lg);
  row.appendChild(c1);

  var c2=el("div","card"); c2.appendChild(el("h2","","Top secret types")); var tc={}; D.secrets.forEach(function(s){tc[s.type]=(tc[s.type]||0)+1;});
  var tl=Object.keys(tc).sort(function(a,b){return tc[b]-tc[a];}).slice(0,7);
  if(!tl.length) c2.appendChild(el("p","","Nothing matched.")).style.color="var(--muted)";
  tl.forEach(function(t){var b=el("div","bar"), r=el("div","row"); r.appendChild(el("span","",t)); r.appendChild(el("b","",String(tc[t]))); b.appendChild(r); var tr=el("div","track"), f=el("div","fill"); f.style.width=(tc[t]/tc[tl[0]]*100)+"%"; tr.appendChild(f); b.appendChild(tr); c2.appendChild(b);});
  row.appendChild(c2);

  var row2=el("div","grid two"); row2.style.marginTop="14px"; v.appendChild(row2);
  var c3=el("div","card"); c3.appendChild(el("h2","","Files with most findings"));
  var top=D.files.filter(function(f){return f.n>0;}).slice(0,8);
  if(!top.length) c3.appendChild(el("p","","No file has findings.")).style.color="var(--muted)";
  else{var t=el("table"); top.forEach(function(f){var tr=el("tr"), td=el("td"); td.appendChild(link(f.url)); td.style.wordBreak="break-all"; var td2=el("td"); td2.appendChild(el("span","badge high",String(f.n))); tr.appendChild(td); tr.appendChild(td2); t.appendChild(tr);}); c3.appendChild(t);}
  row2.appendChild(c3);

  var c4=el("div","card"); c4.appendChild(el("h2","","Scan details"));
  var kv=el("div","kv"); [["Target",D.meta.target],["Date",D.meta.date],["Duration",D.meta.seconds+"s"],["Modules",D.meta.modules],["BrutJS","v"+D.meta.version],["Output",D.meta.dir]].forEach(function(p){kv.appendChild(el("span","",p[0])); var s=el("span","mono",p[1]); s.style.wordBreak="break-all"; kv.appendChild(s);}); c4.appendChild(kv);
  c4.appendChild(el("h2","","Next steps")).style.marginTop="16px";
  var ol=el("ul","check"); ["Validate every key — is it live, what can it access?","Download source maps and rebuild the original source.","Test interesting endpoints for IDOR / auth bypass / SSRF.","Write a clear PoC and report only confirmed impact."].forEach(function(t){ol.appendChild(el("li","",t));}); c4.appendChild(ol);
  row2.appendChild(c4);
}

/* ----------------------------------------------------------- secrets */
function vSecrets(v){
  var c=sevCounts();
  var types=Array.from(new Set(D.secrets.map(function(s){return s.type;}))).sort();
  var items=D.secrets.filter(function(s){return (S.sev==="all"||s.sev===S.sev)&&(S.type==="all"||s.type===S.type)&&matchQ(s.type+" "+s.url+" "+s.value);});
  var tb=el("div","toolbar");
  tb.appendChild(chips([{id:"all",label:"All "+D.secrets.length},{id:"high",label:"High "+c.high},{id:"medium",label:"Medium "+c.medium},{id:"low",label:"Low "+c.low}],S.sev,function(x){S.sev=x; render();}));
  var sel=el("select"); var o=el("option","","All types"); o.value="all"; sel.appendChild(o);
  types.forEach(function(t){var op=el("option","",t); op.value=t; if(S.type===t) op.selected=true; sel.appendChild(op);}); sel.onchange=function(){S.type=sel.value; render();}; tb.appendChild(sel);
  var rv=el("button","btn",S.reveal?"Hide values":"Reveal values"); rv.onclick=function(){S.reveal=!S.reveal; render();}; tb.appendChild(rv);
  var ex=el("button","btn","Export CSV"); ex.onclick=function(){csv("secrets",["severity","type","url","value"],items.map(function(s){return [s.sev,s.type,s.url,s.value];}));}; tb.appendChild(ex);
  tb.appendChild(el("span","count",items.length+" result"+(items.length===1?"":"s"))); v.appendChild(tb);
  if(!items.length) return empty(v,"No secrets match the current filters.");
  pager(v,items,function(s){
    var it=el("div","item"), body=el("div","body"), head=el("div");
    head.appendChild(el("span","badge "+s.sev,s.sev)); var t=el("b","",s.type); t.style.marginLeft="8px"; head.appendChild(t); body.appendChild(head);
    var u=el("div","url"); u.appendChild(link(s.url)); body.appendChild(u);
    var val=el("code","val",S.reveal?s.value:mask(s.value)); var shown=S.reveal; body.appendChild(val);
    var act=el("div","actions"); var r=el("button","btn",shown?"Hide":"Reveal"); r.onclick=function(){shown=!shown; val.textContent=shown?s.value:mask(s.value); r.textContent=shown?"Hide":"Reveal";};
    var cp=el("button","btn","Copy"); cp.onclick=function(){copy(s.value);}; act.appendChild(r); act.appendChild(cp);
    it.appendChild(body); it.appendChild(act); return it;});
}

/* --------------------------------------------------------- endpoints */
var TAGS=[["api",/\/api\b|\/v[0-9]+\//i],["admin",/admin/i],["graphql",/graphql/i],["auth",/auth|login|token|oauth|session/i],["debug",/debug|test|dev|staging|internal|backup|config/i],["upload",/upload|file/i]];
function vEndpoints(v){
  var hot=new Set(D.interesting);
  var items=D.endpoints.filter(function(e){
    if(S.epf==="hot" && !hot.has(e)) return false;
    if(S.epf==="path" && e.charAt(0)!=="/") return false;
    if(S.epf==="full" && !/^https?:/i.test(e)) return false;
    return matchQ(e);});
  var tb=el("div","toolbar");
  tb.appendChild(chips([{id:"all",label:"All"},{id:"hot",label:"Interesting "+D.interesting.length},{id:"path",label:"Paths"},{id:"full",label:"Full URLs"}],S.epf,function(x){S.epf=x; render();}));
  var ex=el("button","btn","Export CSV"); ex.onclick=function(){csv("endpoints",["endpoint"],items.map(function(e){return [e];}));}; tb.appendChild(ex);
  var ca=el("button","btn","Copy all"); ca.onclick=function(){copy(items.join("\n"));}; tb.appendChild(ca);
  tb.appendChild(el("span","count",items.length+" endpoints")); v.appendChild(tb);
  if(!items.length) return empty(v,"No endpoints match.");
  pager(v,items,function(e){
    var it=el("div","item"), body=el("div","body"); var c=el("code","",e); c.style.wordBreak="break-all"; body.appendChild(c);
    TAGS.forEach(function(t){if(t[1].test(e)) body.appendChild(el("span","tag",t[0]));});
    var act=el("div","actions"); var cp=el("button","btn","Copy"); cp.onclick=function(){copy(e);}; act.appendChild(cp);
    it.appendChild(body); it.appendChild(act); it.style.padding="9px 14px"; return it;},200);
}

/* ------------------------------------------------------------- files */
function vFiles(v){
  var items=D.files.filter(function(f){return (S.ff==="all"||(S.ff==="hit"&&f.n>0)||(S.ff==="dup"&&f.dup))&&matchQ(f.url);});
  var tb=el("div","toolbar");
  tb.appendChild(chips([{id:"all",label:"All "+D.files.length},{id:"hit",label:"With findings"},{id:"dup",label:"Duplicates"}],S.ff,function(x){S.ff=x; render();}));
  var ex=el("button","btn","Export CSV"); ex.onclick=function(){csv("js-files",["url","findings","duplicate"],items.map(function(f){return [f.url,f.n,f.dup];}));}; tb.appendChild(ex);
  var ca=el("button","btn","Copy URLs"); ca.onclick=function(){copy(items.map(function(f){return f.url;}).join("\n"));}; tb.appendChild(ca);
  tb.appendChild(el("span","count",items.length+" files")); v.appendChild(tb);
  if(!items.length) return empty(v,"No files match.");
  pager(v,items,function(f){
    var it=el("div","item"), body=el("div","body"), u=el("div"); u.style.wordBreak="break-all"; u.appendChild(link(f.url)); body.appendChild(u);
    var side=el("div","actions"); if(f.dup) side.appendChild(el("span","badge dup","duplicate")); if(f.n>0) side.appendChild(el("span","badge high",f.n+" finding"+(f.n>1?"s":"")));
    var cp=el("button","btn","Copy"); cp.onclick=function(){copy(f.url);}; side.appendChild(cp);
    it.appendChild(body); it.appendChild(side); it.style.padding="9px 14px"; return it;},200);
}

/* -------------------------------------------------------------- maps */
function vMaps(v){
  var items=D.maps.filter(matchQ);
  if(D.maps.length){var a=el("div","alert medium"), d=el("div"); d.appendChild(el("b","","Why this matters")); d.appendChild(el("span","","Exposed .map files let anyone rebuild the original source (comments, internal paths, API routes, sometimes keys). Download them and extract the sources.")); a.appendChild(d); v.appendChild(a);}
  if(!items.length) return empty(v,"No exposed source maps found.");
  items.forEach(function(m){var it=el("div","item"), body=el("div","body"), u=el("div"); u.style.wordBreak="break-all"; u.appendChild(link(m)); body.appendChild(u);
    var act=el("div","actions"); var cp=el("button","btn","Copy"); cp.onclick=function(){copy(m);}; act.appendChild(cp); it.appendChild(body); it.appendChild(act); v.appendChild(it);});
}

/* -------------------------------------------------------- subdomains */
function vSubs(v){
  var items=D.subs.filter(function(s){return matchQ(s.v);});
  var tb=el("div","toolbar"); var ca=el("button","btn","Copy all"); ca.onclick=function(){copy(items.map(function(s){return s.v;}).join("\n"));}; tb.appendChild(ca);
  tb.appendChild(el("span","count",items.length+" subdomains")); v.appendChild(tb);
  if(!items.length) return empty(v,"No subdomains match.");
  pager(v,items,function(s){var it=el("div","item"), body=el("div","body"); body.appendChild(el("code","",s.v)); var act=el("div","actions"); act.appendChild(el("span","badge "+(s.live?"ok":"dup"),s.live?"live":"no response"));
    it.appendChild(body); it.appendChild(act); it.style.padding="9px 14px"; return it;},200);
}

/* ---------------------------------------------------------- scanners */
function vScanners(v){
  var tb=el("div","toolbar");
  tb.appendChild(chips([{id:"mantra",label:"mantra "+D.mantra.length},{id:"sf",label:"SecretFinder "+D.sf.length},{id:"jsecret",label:"jsecret "+D.jsecret.length}],S.scn,function(x){S.scn=x; render();}));
  v.appendChild(tb);
  if(S.scn==="mantra"){
    var items=D.mantra.filter(function(m){return matchQ(m.line);});
    if(!items.length) return empty(v,"No mantra output.");
    pager(v,items,function(m){var it=el("div","item"), body=el("div","body"); var c=el("code","",m.line); c.style.wordBreak="break-all"; body.appendChild(c);
      var act=el("div","actions"); var cp=el("button","btn","Copy"); cp.onclick=function(){copy(m.line);}; act.appendChild(cp); it.appendChild(body); it.appendChild(act); return it;});
  } else {
    var src=D[S.scn].filter(function(b){return matchQ(b.url+" "+b.lines.join(" "));});
    if(!src.length) return empty(v,"No output from this scanner.");
    pager(v,src,function(b){var d=el("details"), s=el("summary",""); s.appendChild(el("span","badge low",String(b.lines.length))); s.appendChild(document.createTextNode(" "+b.url)); d.appendChild(s); d.appendChild(el("pre","",b.lines.join("\n"))); return d;},80);
  }
}

var VIEWS={overview:vOverview,secrets:vSecrets,endpoints:vEndpoints,files:vFiles,maps:vMaps,subs:vSubs,scanners:vScanners};
function render(){
  renderTabs(); var v=$("#view"); v.textContent="";
  var q=$("#q"); q.disabled=(S.tab==="overview"); q.placeholder=q.disabled?"Search is available inside each tab":"Search in "+S.tab+"…";
  VIEWS[S.tab](v);
}

var qt; $("#q").addEventListener("input",function(e){clearTimeout(qt); var val=e.target.value; qt=setTimeout(function(){S.q=val; render();},120);});
document.addEventListener("keydown",function(e){var tag=(e.target.tagName||"").toLowerCase(); if(e.key==="/" && tag!=="input" && tag!=="textarea" && tag!=="select"){e.preventDefault(); var q=$("#q"); if(!q.disabled) q.focus();}});
$("#theme").onclick=function(){var h=document.documentElement; var n=h.getAttribute("data-theme")==="dark"?"light":"dark"; h.setAttribute("data-theme",n); try{localStorage.setItem("brutjs-theme",n);}catch(e){}};
try{var t=localStorage.getItem("brutjs-theme"); if(t) document.documentElement.setAttribute("data-theme",t); }catch(e){}
document.title="BrutJS Report · "+D.meta.target; $("#fv").textContent="v"+D.meta.version;
render();
})();
</script>
</body>
</html>
'''

html = TEMPLATE.replace("/*DATA*/", blob)
with open(os.path.join(out_dir, "report.html"), "w", encoding="utf-8") as f:
    f.write(html)
PYGEN
}

# =============================================================== REPORT
n_mantra=$(grep -c . mantra_results.txt)
n_sf=$(grep -vcE '^(###|$)' secretfinder_results.txt)
n_js=$(grep -vcE '^(###|$)' jsecret_results.txt)
n_bi=$(grep -c . builtin_secrets.txt)
n_ep=$(grep -c . endpoints.txt)
n_api=$(grep -c . api_endpoints.txt)
n_sm=$(grep -c . sourcemaps.txt)
n_sub=0; [[ -f subdomains.txt ]] && n_sub=$(wc -l < subdomains.txt)

{
  echo "# BrutJS Report - $TARGET"
  echo "Generated: $(date '+%F %T')  |  BrutJS v$VERSION  |  Brut Security"
  echo
  echo "## Summary"
  echo "- Subdomains found: $n_sub"
  echo "- JS files collected: $TOTAL  (unique by content: $(wc -l < unique_js.txt))"
  echo "- Built-in secret hits: $n_bi"
  echo "- mantra hits: $n_mantra | SecretFinder lines: $n_sf | jsecret lines: $n_js"
  echo "- Endpoints: $n_ep (interesting: $n_api)"
  echo "- Exposed source maps: $n_sm"
  echo
  echo "## Built-in secret hits (top 100)"; echo '```'; head -100 builtin_secrets.txt; echo '```'
  echo "## Exposed source maps"; echo '```'; cat sourcemaps.txt; echo '```'
  echo "## Interesting endpoints (top 100)"; echo '```'; head -100 api_endpoints.txt; echo '```'
  echo
  echo "> Verify every finding manually before reporting. Test only in-scope targets."
} > report.md

step "Done in ${SECONDS}s"
printf '  %s┌──────────────────────────────────────────────┐%s\n' "$OR" "$NC"
printf '  %s│%s  JS files         : %-25s%s│%s\n' "$OR" "$NC" "$TOTAL" "$OR" "$NC"
printf '  %s│%s  Built-in hits    : %-25s%s│%s\n' "$OR" "$NC" "$n_bi" "$OR" "$NC"
printf '  %s│%s  mantra hits      : %-25s%s│%s\n' "$OR" "$NC" "$n_mantra" "$OR" "$NC"
printf '  %s│%s  SecretFinder     : %-25s%s│%s\n' "$OR" "$NC" "$n_sf" "$OR" "$NC"
printf '  %s│%s  jsecret          : %-25s%s│%s\n' "$OR" "$NC" "$n_js" "$OR" "$NC"
printf '  %s│%s  Endpoints        : %-25s%s│%s\n' "$OR" "$NC" "$n_ep" "$OR" "$NC"
printf '  %s│%s  Source maps      : %-25s%s│%s\n' "$OR" "$NC" "$n_sm" "$OR" "$NC"
printf '  %s└──────────────────────────────────────────────┘%s\n' "$OR" "$NC"
gen_html && ok "HTML report : $OUTABS/report.html" || warn "HTML report not generated"
ok "Markdown    : $OUTABS/report.md"
if [[ $OPEN -eq 1 && -f report.html ]]; then
  if have xdg-open; then xdg-open "$OUTABS/report.html" >/dev/null 2>&1 &
  elif have open; then open "$OUTABS/report.html" >/dev/null 2>&1 &
  else warn "no opener found - open file://$OUTABS/report.html manually"; fi
fi
warn "Verify findings manually before reporting."

if [[ $NOTIFY -eq 1 ]]; then
  MSG="BrutJS done: $TARGET | JS: $TOTAL | builtin: $n_bi | mantra: $n_mantra | SF: $n_sf | jsecret: $n_js | maps: $n_sm | ${SECONDS}s"
  [[ -n "$TG_BOT_TOKEN" && -n "$TG_CHAT_ID" ]] && curl -s -X POST "https://api.telegram.org/bot${TG_BOT_TOKEN}/sendMessage" \
      -d chat_id="$TG_CHAT_ID" --data-urlencode text="$MSG" >/dev/null && ok "Telegram notified"
  [[ -n "$DISCORD_WEBHOOK" ]] && curl -s -H 'Content-Type: application/json' -d "{\"content\":\"$MSG\"}" "$DISCORD_WEBHOOK" >/dev/null && ok "Discord notified"
  [[ -z "$TG_BOT_TOKEN$DISCORD_WEBHOOK" ]] && warn "--notify set but no TG_BOT_TOKEN/TG_CHAT_ID or DISCORD_WEBHOOK in environment"
fi
