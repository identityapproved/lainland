#!/usr/bin/env bash
set -o pipefail

ESC=$'\033'
RST="${ESC}[0m"
col() { printf '%s[38;2;%sm' "$ESC" "$1"; }

# Lain palette. The names are roles, not hues: the old set was Tokyo Night and
# was named BLUE/GREEN/PURPLE, which stops being true the moment the palette
# changes. Lain has no blue, green or violet -- it is two ramps, rose (Fore) for
# chrome and identity, ochre (High) for content and metadata, over black.
#
#   HOST    foretertiary  #A05969   machine name, deliberately quieter than cwd
#   CWD     highprimary   #C1B48E   where you are: the line's primary content
#   BRANCH  success-fg    #FFDCB9   git branch, and added lines
#   MODEL   foreprimary   #CE7688   chrome body text
#   META    highsecondary #B5A985   output style, cost
#   ALERT   accent        #FFB1C3   dirty tree, context pressure, removed lines
#   TOKENS  hightertiary  #A49978   token counters
#   DIM     foresenary    #804654   version, secondary numbers
#   SEP     backsenary    #5A5A5A   brackets and pipes; structure, not content
#
# error-bg #930006 is deliberately unused: the palette marks it fill-only and it
# fails contrast as text on black.
HOST=$(col '160;89;105')
CWD=$(col '193;180;142')
BRANCH=$(col '255;220;185')
MODEL=$(col '206;118;136')
META=$(col '181;169;133')
ALERT=$(col '255;177;195')
TOKENS=$(col '164;153;120')
DIM=$(col '128;70;84')
SEP=$(col '90;90;90')

input=$(cat)

if ! command -v jq >/dev/null 2>&1; then
  printf '%s[Claude Code | jq unavailable]%s' "$ALERT" "$RST"
  exit 0
fi

{
  IFS= read -r cwd
  IFS= read -r model
  IFS= read -r version
  IFS= read -r style
  IFS= read -r added
  IFS= read -r removed
  IFS= read -r usd
  IFS= read -r ms
  IFS= read -r used
  IFS= read -r limit
  IFS= read -r tok_in
  IFS= read -r tok_out
  IFS= read -r tok_cw
  IFS= read -r tok_cr
} < <(
  printf '%s' "$input" | jq -r '
    [ (.workspace.current_dir // .cwd // "")
    , (.model.display_name // "?")
    , (.version // "?")
    , (.output_style.name // "default")
    , (.cost.total_lines_added // 0)
    , (.cost.total_lines_removed // 0)
    , (.cost.total_cost_usd // 0)
    , (.cost.total_duration_ms // 0)
    , ((.context.used_tokens // .context.total_tokens) // 0)
    , ((.context.max_tokens // .context.context_window) // 0)
    , (.cost.total_input_tokens // .tokens.input // 0)
    , (.cost.total_output_tokens // .tokens.output // 0)
    , (.cost.total_cache_write_tokens // .tokens.cache_write // 0)
    , (.cost.total_cache_read_tokens // .tokens.cache_read // 0)
    ] | .[]'
)

[[ -z "$cwd" ]] && cwd=$PWD

display=$cwd
case "$cwd" in
  "$HOME"*) display="~${cwd#"$HOME"}" ;;
esac

host=$(hostname -s 2>/dev/null || printf '?')
# status would otherwise take index.lock to refresh the index and race git add/commit
export GIT_OPTIONAL_LOCKS=0
branch=$(git -C "$cwd" branch --show-current 2>/dev/null || true)
location="${HOST}${host}${RST} ${CWD}${display}${RST}"
if [[ -n "$branch" ]]; then
  dirty=""
  [[ -n "$(git -C "$cwd" status --porcelain 2>/dev/null)" ]] && dirty="${ALERT}*${RST}"
  location="${location} ${BRANCH}(${branch}${RST}${dirty}${BRANCH})${RST}"
fi

separator="${SEP} | ${RST}"
line="${SEP}[${RST}${location}${SEP}]${RST}${separator}${MODEL}${model}${RST}"
[[ -n "$style" && "$style" != "default" ]] && line="${line}${separator}${META}style:${style}${RST}"
line="${line}${separator}${DIM}v${version}${RST}"

format_count() {
  local value=${1:-0}
  if (( value >= 1000000 )); then
    printf '%dM' $((value / 1000000))
  elif (( value >= 1000 )); then
    printf '%dk' $((value / 1000))
  else
    printf '%d' "$value"
  fi
}

if (( used > 0 && limit > 0 )); then
  percent=$((100 * used / limit))
  line="${line}${separator}${ALERT}ctx ${percent}%${RST} ${DIM}$(format_count "$used")/$(format_count "$limit")${RST}"
fi

if (( tok_in + tok_out > 0 )); then
  line="${line}${separator}${TOKENS}in:$(format_count "$tok_in") out:$(format_count "$tok_out")${RST}"
  if (( tok_cw > 0 || tok_cr > 0 )); then
    line="${line} ${DIM}cw:$(format_count "$tok_cw") cr:$(format_count "$tok_cr")${RST}"
  fi
fi

if [[ "$added" != "0" || "$removed" != "0" ]]; then
  line="${line}${separator}${BRANCH}+${added}${RST}/${ALERT}-${removed}${RST}"
fi

if awk "BEGIN { exit !($usd > 0) }" 2>/dev/null; then
  line="${line}${separator}${META}\$$(printf '%.2f' "$usd")${RST}"
fi

milliseconds=${ms%.*}
if [[ -n "$milliseconds" ]] && (( milliseconds > 0 )); then
  seconds=$((milliseconds / 1000))
  if (( seconds >= 60 )); then
    line="${line}${separator}${DIM}$((seconds / 60))m$((seconds % 60))s${RST}"
  else
    line="${line}${separator}${DIM}${seconds}s${RST}"
  fi
fi

printf '%s' "$line"
