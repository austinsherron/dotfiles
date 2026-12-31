#!/usr/bin/env bash
#
# PreToolUse hook for shell commands: blocks commands that would dump large output into context.
# Works as a claude-code or codex hook (matcher "Bash") and as an antigravity hook (matcher
# "run_command").
#
# Checks each `&&`/`||`/`;`-separated segment of an unpiped command:
#   * `cat FILE...`             -- blocked when the files total more than the size limit.
#   * `git diff|show|log ...`   -- blocked when the output exceeds the size limit (measured
#                                  by running the read-only git command first).
#   * `git worktree add ...`    -- blocked w/out `-q`/`--quiet` (it prints a progress dump).
#
# claude-code and codex: exit 2 blocks the call and sends stderr back to the agent.
# antigravity: a {"decision":"deny"} object on stdout blocks the call; its reason goes back to the
# agent.
#
# Env:
#   CLAUDE_BASH_GUARD_MAX_BYTES  size limit in bytes (default: 16000, ~4k tokens)
#
# Escape hatch: include `# allow-large-output` in the command.

set -uo pipefail

MAX_BYTES="${CLAUDE_BASH_GUARD_MAX_BYTES:-16000}"

input="$(cat)"
cmd="$(jq -r '.tool_input.command // .toolCall.args.CommandLine // empty' <<< "$input")"
antigravity="$(jq -r 'has("toolCall")' <<< "$input")"
cwd="$(jq -r '.cwd // empty' <<< "$input")"
[[ -n "$cmd" ]] || exit 0
[[ -n "$cwd" && -d "$cwd" ]] || cwd="$PWD"

# Already filtered, redirected, or explicitly allowed.
[[ "$cmd" == *"|"* || "$cmd" == *">"* || "$cmd" == *"<<"* ]] && exit 0
[[ "$cmd" == *"allow-large-output"* ]] && exit 0

block() {
  local reason
  reason="Blocked by bash-output-guard: $1"$'\n'"Pipe the output through head/tail/grep (or add"
  reason+=" --stat/--name-only), read files in ranges, or append '# allow-large-output' if you"
  reason+=" need all of it."

  if [[ "$antigravity" == "true" ]]; then
    jq -n --arg reason "$reason" '{decision: "deny", reason: $reason}'
    exit 0
  fi

  echo "$reason" >&2
  exit 2
}

# Splits on &&, ||, ; and newlines. Good enough for the simple commands we check.
segments="$(sed -E 's/(&&|\|\||;)/\n/g' <<< "$cmd")"

while IFS= read -r seg; do
  seg="${seg#"${seg%%[![:space:]]*}"}"
  [[ -n "$seg" ]] || continue

  # Track `cd` so size checks run in the right directory.
  if [[ "$seg" =~ ^cd[[:space:]]+(.+)$ ]]; then
    dir="${BASH_REMATCH[1]%"${BASH_REMATCH[1]##*[![:space:]]}"}"
    dir="${dir//\"/}"
    dir="${dir//\'/}"
    dir="${dir/#\~/$HOME}"
    [[ "$dir" == /* ]] || dir="$cwd/$dir"
    [[ -d "$dir" ]] && cwd="$dir"
    continue
  fi

  # cat FILE...
  if [[ "$seg" =~ ^cat([[:space:]]|$) ]]; then
    total=0
    read -ra words <<< "${seg#cat}"
    for word in "${words[@]}"; do
      [[ "$word" == -* ]] && continue
      word="${word//\"/}"
      word="${word//\'/}"
      word="${word/#\~/$HOME}"
      [[ "$word" == /* ]] || word="$cwd/$word"
      [[ -f "$word" ]] && total=$((total + $(wc -c < "$word")))
    done
    ((total > MAX_BYTES)) && block "\`cat\` would print ${total} bytes (limit ${MAX_BYTES})."
    continue
  fi

  # git worktree add w/out --quiet
  if [[ "$seg" =~ ^git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+worktree[[:space:]]+add ]]; then
    [[ "$seg" =~ [[:space:]](-q|--quiet)([[:space:]]|$) ]] ||
      block "\`git worktree add\` prints a large progress dump; add --quiet."
    continue
  fi

  # git diff/show/log: measure the real output size. Skip anything w/ substitutions or
  # an --output flag, so running the segment here stays read-only.
  if [[ "$seg" =~ ^git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+(diff|show|log)([[:space:]]|$) ]]; then
    [[ "$seg" == *'$('* || "$seg" == *'`'* || "$seg" == *"--output"* ]] && continue
    size="$(cd "$cwd" && GIT_PAGER=cat bash -c "$seg" 2> /dev/null |
      head -c $((MAX_BYTES + 1)) | wc -c | tr -d ' ')"
    ((size > MAX_BYTES)) && block "\`${seg%% -*}\` output exceeds ${MAX_BYTES} bytes."
    continue
  fi
done <<< "$segments"

exit 0
