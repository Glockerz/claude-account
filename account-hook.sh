#!/usr/bin/env bash
# UserPromptSubmit hook: handles "/account [n|save]" (or "acct [n|save]") locally,
# so switching works even when the current account has no usage left.
prompt=$(jq -r '.prompt // ""')
re='^[[:space:]]*/?(account|acct)([[:space:]]+([^[:space:]]+))?[[:space:]]*$'
[[ $prompt =~ $re ]] || exit 0
arg=${BASH_REMATCH[3]}
out=$(claude-account $arg 2>&1)
if [[ $out == Switched\ to* ]]; then
  out+=$'\n'"Type /exit, then run \`claude\` (or \`claude -c\` to keep this chat)."
elif [[ -z $arg ]]; then
  out+=$'\n'"Type /account <number> to switch."
fi
jq -n --arg r "$out" '{decision:"block", reason:$r}'
