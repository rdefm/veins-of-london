#!/usr/bin/env bash
# Enforces CLAUDE.md's comment + CODEMAP policy:
#   1. No CODEMAP.md table row over CODEMAP_ROW_CAP characters.
#   2. No .gd comment line using history vocabulary (ticket numbers, "used
#      to", "no longer", "previously", "old X", "deleted", "removed",
#      "renamed") -- comments describe what the code does now, not its past.
#   3. No `*_CARD := <int>` constants or `while` loops on cardIndex in tests/.
# A file listed in lint_tokens_allowlist.txt is skipped by both checks; any
# violation in a non-allowlisted file fails the lint. Plain bash/grep/awk,
# no godot required -- one grep pass per check, filtered by a single awk
# pass (not a subprocess per matched line, which is what made an earlier
# version of this script take minutes instead of ~1s).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ALLOWLIST="$SCRIPT_DIR/lint_tokens_allowlist.txt"
CODEMAP_ROW_CAP=400
VOCAB_REGEX='#.*(ticket[[:space:]]+[0-9]+|used to|no longer|previously|\bold[[:space:]]+[a-zA-Z]|deleted|removed|renamed)'

cd "$PROJECT_DIR"

status=0

# --- 1. CODEMAP.md row-length cap ---
if ! grep -qxF "CODEMAP.md" "$ALLOWLIST"; then
	while IFS=: read -r line_no line; do
		len=${#line}
		if [ "$len" -gt "$CODEMAP_ROW_CAP" ]; then
			echo "CODEMAP.md:${line_no}: row exceeds ${CODEMAP_ROW_CAP}-char cap (${len} chars)"
			status=1
		fi
	done < <(grep -n '^|' CODEMAP.md | grep -Ev '^[0-9]+:\| *-+ *\|')
fi

# --- 2. GDScript comment history-vocabulary check ---
# Mirrors check_runner.gd's file set: skip dot-dirs, top-level addons/, and
# android/build (vendored/generated, never project source).
vocab_hits="$(grep -rniE "$VOCAB_REGEX" --include='*.gd' \
	--exclude-dir='.?*' --exclude-dir=addons --exclude-dir=android . || true)"

if [ -n "$vocab_hits" ]; then
	vocab_report="$(printf '%s\n' "$vocab_hits" | awk -F: -v allowlist="$ALLOWLIST" '
		BEGIN {
			while ((getline line < allowlist) > 0) {
				if (line != "") allowed[line] = 1
			}
		}
		{
			file = $1
			sub(/^\.\//, "", file)
			if (!(file in allowed)) {
				print file ":" $2 ": comment uses history vocabulary"
			}
		}
	')"
	if [ -n "$vocab_report" ]; then
		printf '%s\n' "$vocab_report"
		status=1
	fi
fi

# --- 3. Raw card-index guard in tests/ ---
# Tests address event cards by key and cap walk loops. Flags `*_CARD := <int>`
# constants and `while` loops conditioned on cardIndex. A tests/ file listed in
# the allowlist (with a "# reason" line above it) is skipped.
CARD_REGEX='(_CARD[A-Z0-9_]*[[:space:]]*(:=|:[[:space:]]*int[[:space:]]*=|=)[[:space:]]*[0-9]+)|(^[[:space:]]*while\b.*(cardIndex|card_index))'
card_hits="$(grep -rnE "$CARD_REGEX" --include='*.gd' tests || true)"
if [ -n "$card_hits" ]; then
	card_report="$(printf '%s\n' "$card_hits" | awk -F: -v allowlist="$ALLOWLIST" '
		BEGIN {
			while ((getline line < allowlist) > 0) {
				if (line != "") allowed[line] = 1
			}
		}
		{
			if (!($1 in allowed)) {
				print $1 ":" $2 ": raw card index (use card keys, cap walk loops)"
			}
		}
	')"
	if [ -n "$card_report" ]; then
		printf '%s\n' "$card_report"
		status=1
	fi
fi

# --- 4. No direct state_changed.emit() in systems/ ---
# Systems call EventBus.mark_changed() (coalesced); only EventBus flushes.
emit_hits="$(grep -rnE '^[^#]*state_changed\.emit\(' --include='*.gd' systems || true)"
if [ -n "$emit_hits" ]; then
	printf '%s\n' "$emit_hits" | awk -F: '{print $1 ":" $2 ": direct state_changed.emit() (use EventBus.mark_changed())"}'
	status=1
fi

# --- 5. Player cash is written only by Bank (and the debug systems) ---
# Bank.credit / Bank.debit are the one cash seam. Flags assignment to
# ["cash"] / .cash outside the allowed files.
CASH_REGEX='\[("|'"'"')cash("|'"'"')\][[:space:]]*([-+*/]?=)[^=]|\.cash[[:space:]]*[-+*/]?=[^=]'
CASH_ALLOWED='systems/bank.gd systems/debug_start.gd systems/debug_tools.gd'
cash_hits="$(grep -rnE "$CASH_REGEX" --include='*.gd' \
	--exclude-dir='.?*' --exclude-dir=addons --exclude-dir=android \
	--exclude-dir=tests --exclude-dir=scripts --exclude-dir=tools . || true)"
if [ -n "$cash_hits" ]; then
	cash_report="$(printf '%s\n' "$cash_hits" | awk -F: -v ok="$CASH_ALLOWED" '
		BEGIN { n = split(ok, a, " "); for (i = 1; i <= n; i++) allowed[a[i]] = 1 }
		{
			file = $1
			sub(/^\.\//, "", file)
			if (!(file in allowed)) print file ":" $2 ": direct cash write (use Bank.credit/Bank.debit)"
		}
	')"
	if [ -n "$cash_report" ]; then
		printf '%s\n' "$cash_report"
		status=1
	fi
fi

# --- 6. Key state slices are written only by their owner system ---
# Owner table: slice:owner-file. Flags a write through state["slice"] (assign,
# compound-assign, append/erase/clear/merge/...) from any other file in systems/,
# scenes/, autoload/. Pre-existing hits are file:line entries in
# lint_slice_writers_allowlist.txt; new code must go through the owner's API.
SLICE_OWNERS='turf:systems/turf.gd market:systems/market.gd shares:systems/shares.gd objectives:systems/objectives.gd muscle:systems/muscle.gd'
SLICE_ALLOWLIST="$SCRIPT_DIR/lint_slice_writers_allowlist.txt"
SLICE_NAMES="turf|market|shares|objectives|muscle"
SLICE_REGEX='state\[("|'"'"')('"$SLICE_NAMES"')("|'"'"')\]([^#]*[^=!<>:]=[^=]|[^#]*\.(append|append_array|erase|clear|merge|insert|push_back|pop_back|pop_front|remove_at|sort|resize)\()'
slice_hits="$(grep -rnE "$SLICE_REGEX" --include='*.gd' systems scenes autoload || true)"
if [ -n "$slice_hits" ]; then
	slice_report="$(printf '%s\n' "$slice_hits" | awk -F: -v owners="$SLICE_OWNERS" -v allow="$SLICE_ALLOWLIST" '
		BEGIN {
			n = split(owners, o, " ")
			for (i = 1; i <= n; i++) { split(o[i], kv, ":"); owner[kv[1]] = kv[2] }
			while ((getline l < allow) > 0) { if (l !~ /^#/ && l != "") ok[l] = 1 }
		}
		{
			file = $1; line = $2
			text = $0; sub(/^[^:]*:[^:]*:/, "", text)
			if (match(text, /state\[["\x27](turf|market|shares|objectives|muscle)["\x27]\]/)) {
				slice = substr(text, RSTART, RLENGTH)
				gsub(/state\[["\x27]|["\x27]\]/, "", slice)
				if (file != owner[slice] && !((file ":" line) in ok))
					print file ":" line ": write to state." slice " outside " owner[slice] " (use its API)"
			}
		}
	')"
	if [ -n "$slice_report" ]; then
		printf '%s\n' "$slice_report"
		status=1
	fi
fi

exit $status
