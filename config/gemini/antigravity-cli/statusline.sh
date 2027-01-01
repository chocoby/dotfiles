#!/bin/bash

# Antigravity CLI status line matching dot_claude/statusline.sh:
#   model:[Gemini Neon] | effort:high | branch:[main] wt:[name] | pr:[#12] | 5h:1%(2h25m) wk:12%(1d2h) | ctx:14%

input=$(cat)
if [[ -z "${input//[[:space:]]/}" ]]; then
  input='{}'
fi

dir=""
branch=""
if parsed=$(jq -r '
  (if type == "object" then . else {} end)
  | [(.workspace.current_dir? // .cwd? // ""), (.vcs.branch? // "")]
  | map(if type == "string" then . else "" end)
  | join("\u001f")
' <<<"$input" 2>/dev/null); then
  IFS=$'\x1f' read -r dir branch <<<"$parsed"
else
  input='{}'
fi

worktree=""
if [[ -n "$dir" ]]; then
  if [[ -z "$branch" ]]; then
    branch=$(git --no-optional-locks -C "$dir" branch --show-current 2>/dev/null || true)
  fi
  git_dirs=$(git --no-optional-locks -C "$dir" rev-parse --path-format=absolute --git-dir --git-common-dir 2>/dev/null \
    || git --no-optional-locks -C "$dir" rev-parse --git-dir --git-common-dir 2>/dev/null \
    || true)
  if [[ -n "$git_dirs" ]]; then
    git_dir=${git_dirs%%$'\n'*}
    git_common_dir=${git_dirs#*$'\n'}
    git_dir=${git_dir%/}
    git_common_dir=${git_common_dir%/}
    if [[ -n "$git_dir" && -n "$git_common_dir" && "$git_dir" != "$git_common_dir" ]]; then
      worktree=${git_dir##*/}
    fi
  fi
fi

jq -r --arg branch "$branch" --arg wt "$worktree" '
  def color($code): "\u001b[\($code)m\(.)\u001b[0m";
  def dim: color(2);
  def percent: if . < 0 then 0 elif . > 100 then 100 else . end | round;

  def normalize_model($effort):
    select(type == "string" and length > 0)
    | (capture("(?<family>opus|sonnet|haiku)\\s+(?<version>\\d+(\\.\\d+)?)"; "i")
        | "\(.family[:1] | ascii_upcase)\(.family[1:] | ascii_downcase) \(.version)")
      // (if $effort != null then sub("\\s*\\((low|medium|high|xhigh|extra|max)\\)\\s*$"; ""; "i") else . end | .[:20])
    | select(length > 0);

  def quota_entry:
    select(type == "object" and (.disabled // false | not) and (.remaining_fraction | type) == "number")
    | {
        used: ((1 - .remaining_fraction) * 100 | percent),
        reset_in: (
          if (.reset_in_seconds | type) == "number" then .reset_in_seconds
          elif (.reset_time | type) == "string" then (((.reset_time | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601?) // now) - now)
          else 0 end
        )
      };

  def quota_bucket($prefix; $suffix):
    (.quota | select(type == "object")) as $q
    | "\($prefix)\($suffix)" as $key
    | (if ($q | has($key)) then
         ($q[$key] | quota_entry)
       else
         ($q | to_entries
           | map(select(.key | test("(^|-)\($suffix)$") and ((startswith("gemini-") or startswith("3p-")) | not))
             | .value | quota_entry)
           | first)
       end) // null;

  def normalize:
    (if type == "object" then . else {} end)
    | (.model.effort? | if type == "string" and length > 0 then ascii_downcase else null end) as $effort
    | (if ((.model.id? // .model.display_name? // "") | tostring | test("claude|gpt|openai|anthropic|3p"; "i"))
       then "3p-" else "gemini-" end) as $prefix
    | {
        model: ((.model.display_name? | normalize_model($effort)) // null),
        effort: $effort,
        branch: (($branch | select(. != "")) // null),
        worktree: (($wt | select(. != "")) // null),
        pr: ((.pr.number? | select(type == "number")) // null),
        five_hour: (quota_bucket($prefix; "5h") // null),
        weekly: (quota_bucket($prefix; "weekly") // null),
        ctx: (if (.context_window.used_percentage? | type) == "number" then .context_window.used_percentage else 0 end | percent)
      };

  def render_effort:
    . as $level
    | "effort:\(.)"
    | color({low: "2", high: "33", xhigh: "35", extra: "35", max: "1;35"}[$level] // "36");

  def bracketed($label): "\("\($label):[" | dim)\(color(36))\("]" | dim)";

  def resets_in:
    (. / 60 | floor)
    | if . <= 0 then ""
      elif . >= 1440 then "(\(. / 1440 | floor)d\(. % 1440 / 60 | floor)h)" | dim
      else "(\(. / 60 | floor)h\(. % 60)m)" | dim end;

  def render_limit($label):
    select(. != null)
    | (if .used >= 90 then 31 elif .used >= 70 then 33 else 32 end) as $code
    | "\($label)\("\(.used)%" | color($code))\(.reset_in | resets_in)";

  normalize
  | [
      (.model | select(. != null) | "model:[\(.)]" | color(36)),
      (.effort | select(. != null) | render_effort),
      ([
        (.branch | select(. != null) | bracketed("branch")),
        (.worktree | select(. != null) | bracketed("wt"))
      ] | select(length > 0) | join(" ")),
      (.pr | select(. != null) | "#\(.)" | bracketed("pr")),
      ([
        (.five_hour | render_limit("5h:")),
        (.weekly | render_limit("wk:" | dim))
      ] | select(length > 0) | join(" ")),
      "ctx:\(
        if .ctx >= 85 then "\(.ctx)% CRITICAL" | color(31)
        elif .ctx >= 80 then "\(.ctx)% COMPRESS?" | color(33)
        elif .ctx >= 70 then "\(.ctx)%" | color(33)
        else "\(.ctx)%" | color(32) end)"
    ]
  | join(" | " | dim)
' <<<"$input"
