#!/usr/bin/env sh
# Park the drop-down console flush with the screen top. With the bar up, tuck
# its 2px top border under waybar's 2px bottom border so they read as one line.
set -eu

# Gaps are symmetric, so a top inset larger than the bottom one is the bar.
y=$(swaymsg -t get_tree | jq -r '
  .nodes[] | .rect as $o
  | .nodes[] | select(.type == "workspace" and .name != "__i3_scratch")
  | select(any(.floating_nodes[]; .app_id // "" | test("(^|[.])console$")))
  | (.rect.y - $o.y) as $top
  | ($o.y + $o.height - .rect.y - .rect.height) as $gap
  | if $top > $gap then 0 - $gap - 2 else 0 - $gap end')
[ -n "$y" ] || exit 0

swaymsg -q -- "[app_id=\"(^|[.])console\$\"] move position 5 ppt $y px"
