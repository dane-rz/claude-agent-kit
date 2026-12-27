#!/usr/bin/env bash

input=$(cat)

model_id=$(echo "$input" | jq -r '.model.id // "unknown"')
used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')

# Shorten model ID to a readable short name
# e.g. "claude-opus-4-6" -> "opus-4-6"
short_model=$(echo "$model_id" | sed 's/^claude-//')

# Build progress bar (10 blocks wide)
if [ -n "$used_pct" ]; then
  filled=$(echo "$used_pct" | awk '{printf "%d", int($1 / 10 + 0.5)}')
  empty=$((10 - filled))
  bar=""
  for i in $(seq 1 "$filled"); do bar="${bar}█"; done
  for i in $(seq 1 "$empty");  do bar="${bar}░"; done
  pct_display=$(printf "%d" "$used_pct")
  printf "%s | [%s] %s%%" "$short_model" "$bar" "$pct_display"
else
  printf "%s | [░░░░░░░░░░] -" "$short_model"
fi
