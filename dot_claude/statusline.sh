#!/bin/bash

# Reproduce the main line of the oh-my-claudecode HUD without the plugin:
#   model:[Fable 5.2] | effort:medium | branch:[main] wt:[name] | pr:[#12] | 5h:1%(2h25m) wk:12%(14h15m) | session:0m | ctx:0%
# Formats, colors and thresholds follow the HUD's element renderers. Only data
# from the status line stdin is used, so the per-model weekly and extra-usage
# buckets (the HUD reads them from the OAuth usage API) are not shown.
# pr:[...] is not a HUD element; it borrows the format of branch:[...].

input=$(cat)
dir=$(jq -r '.workspace.current_dir // .cwd // ""' <<<"$input")
branch=$(git --no-optional-locks -C "$dir" branch --show-current 2>/dev/null)

jq -r --arg branch "$branch" '
  def color($code): "\u001b[\($code)m\(.)\u001b[0m";
  def dim: color(2);
  def percent: if . < 0 then 0 elif . > 100 then 100 else . end | round;

  def model:
    (capture("(?<family>opus|sonnet|haiku)\\s+(?<version>\\d+(\\.\\d+)?)"; "i")
      | "\(.family[:1] | ascii_upcase)\(.family[1:] | ascii_downcase) \(.version)")
    // .[:20]
    | "model:[\(.)]" | color(36);

  def effort:
    . as $level
    | "effort:\(.)"
    | color({low: "2", high: "33", xhigh: "35", max: "1;35"}[$level] // "36");

  def bracketed($label): "\("\($label):[" | dim)\(color(36))\("]" | dim)";

  def resets_in:
    ((. // 0) - now) / 60 | floor
    | if . <= 0 then ""
      elif . >= 1440 then "(\(. / 1440 | floor)d\(. % 1440 / 60 | floor)h)" | dim
      else "(\(. / 60 | floor)h\(. % 60)m)" | dim end;

  def limit($label):
    select(.used_percentage != null)
    | (.used_percentage | percent) as $used
    | (if $used >= 90 then 31 elif $used >= 70 then 33 else 32 end) as $code
    | "\($label)\("\($used)%" | color($code))\(.resets_at | resets_in)";

  (.context_window.used_percentage // 0 | percent) as $ctx
  | ((.cost.total_duration_ms // 0) / 60000 | floor) as $minutes
  | [
      (.model.display_name | select(. != null) | model),
      (.effort.level | select(. != null) | effort),
      ([
        ($branch | select(. != "") | bracketed("branch")),
        (.workspace.git_worktree // .worktree.name | select(. != null) | bracketed("wt"))
      ] | select(length > 0) | join(" ")),
      (.pr.number | select(. != null) | "#\(.)" | bracketed("pr")),
      ([
        (.rate_limits.five_hour | limit("5h:")),
        (.rate_limits.seven_day | limit("wk:" | dim))
      ] | select(length > 0) | join(" ")),
      "session:\("\($minutes)m" | color(
        if $minutes > 120 or $ctx > 85 then 31
        elif $minutes > 60 or $ctx > 70 then 33
        else 32 end))",
      "ctx:\(
        if $ctx >= 85 then "\($ctx)% CRITICAL" | color(31)
        elif $ctx >= 80 then "\($ctx)% COMPRESS?" | color(33)
        elif $ctx >= 70 then "\($ctx)%" | color(33)
        else "\($ctx)%" | color(32) end)"
    ]
  | join(" | " | dim)
' <<<"$input"
