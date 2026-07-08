#!/bin/bash
# Claude Code status line — replicates the oh-my-zsh "agnoster" powerline look:
# [host (ssh only)] > /path > ⎇ branch (dirty/clean) > Ctx% > tokens > $cost > 5h/7d rate limits

input=$(cat)
cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
[ -n "$cwd" ] && cd "$cwd" 2>/dev/null

ARROW=$''
ESC=$'\033'

segments=()   # each entry: "bg|fg|text"

# Context segment (user@host) — agnoster only shows this over SSH, mirror that.
if [ -n "$SSH_CONNECTION" ] || [ -n "$SSH_TTY" ]; then
  segments+=("240|250|$(whoami)@$(hostname -s)")
fi

# Path segment (blue, like agnoster's dir segment)
pwd_display=$(pwd | sed "s|^$HOME|~|")
segments+=("39|255|${pwd_display}")

# Git segment (green when clean, yellow/orange when dirty) — locks skipped.
if git --no-optional-locks rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  branch=$(git --no-optional-locks symbolic-ref --short HEAD 2>/dev/null || \
           git --no-optional-locks rev-parse --short HEAD 2>/dev/null)
  if [ -n "$branch" ]; then
    if [ -n "$(git --no-optional-locks status --porcelain 2>/dev/null)" ]; then
      segments+=("178|232|⎇ ${branch} ✗")
    else
      segments+=("64|232|⎇ ${branch} ✔")
    fi
  fi
fi

# Context window usage segment
ctx_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
if [ -n "$ctx_pct" ]; then
  ctx_display=$(awk -v p="$ctx_pct" 'BEGIN{printf "%.0f", p}')
  segments+=("24|255|Ctx ${ctx_display}%")
fi

# Token usage segment (input + output tokens currently in context)
in_tok=$(echo "$input" | jq -r '.context_window.total_input_tokens // 0')
out_tok=$(echo "$input" | jq -r '.context_window.total_output_tokens // 0')
total_tok=$((in_tok + out_tok))
if [ "$total_tok" -gt 0 ]; then
  if [ "$total_tok" -ge 1000 ]; then
    tok_display=$(awk -v t="$total_tok" 'BEGIN{printf "%.1fk", t/1000}')
  else
    tok_display="${total_tok}"
  fi
  segments+=("60|255|${tok_display} tok")
fi

# Session cost segment
cost=$(echo "$input" | jq -r '.cost.total_cost_usd // empty')
if [ -n "$cost" ]; then
  cost_display=$(awk -v c="$cost" 'BEGIN{printf "$%.2f", c}')
  segments+=("22|255|${cost_display}")
fi

# Rate limit usage segment (5-hour session / 7-day week)
five_pct=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
week_pct=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
if [ -n "$five_pct" ] || [ -n "$week_pct" ]; then
  rl_display=""
  [ -n "$five_pct" ] && rl_display="5h $(awk -v p="$five_pct" 'BEGIN{printf "%.0f", p}')%"
  if [ -n "$week_pct" ]; then
    [ -n "$rl_display" ] && rl_display="${rl_display} "
    rl_display="${rl_display}7d $(awk -v p="$week_pct" 'BEGIN{printf "%.0f", p}')%"
  fi
  segments+=("94|255|${rl_display}")
fi

out=""
prev_bg=""
for seg in "${segments[@]}"; do
  IFS='|' read -r bg fg text <<< "$seg"
  if [ -n "$prev_bg" ]; then
    out="${out}${ESC}[38;5;${prev_bg}m${ESC}[48;5;${bg}m${ARROW}"
  fi
  out="${out}${ESC}[38;5;${fg}m${ESC}[48;5;${bg}m ${text} "
  prev_bg="$bg"
done

if [ -n "$prev_bg" ]; then
  out="${out}${ESC}[0m${ESC}[38;5;${prev_bg}m${ARROW}${ESC}[0m"
fi

printf '%s\n' "$out"
