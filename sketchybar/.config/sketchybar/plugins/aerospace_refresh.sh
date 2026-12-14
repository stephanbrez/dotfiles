#!/usr/bin/env bash

# This script updates ALL spaces when workspace changes
source "$CONFIG_DIR/colors.sh"

FOCUSED_WORKSPACE=$(aerospace list-workspaces --focused)

# Self-heal: re-run the workspace item-creation script first. It is
# idempotent (skips items that already exist) and re-creates any that are
# missing — e.g. after a bar reload while the aerospace daemon was still
# starting post-macOS-update. Running it before the color loop below means
# healed items also get the correct label color right away.
. "$CONFIG_DIR/items/space.sh"

# Update all workspaces
for sid in $(aerospace list-workspaces --all); do
  if [ "$sid" = "$FOCUSED_WORKSPACE" ]; then
    # Focused workspace - pink label
    sketchybar --set space."$sid" label.color="$PINK"
  else
    # Unfocused workspace - white label
    sketchybar --set space."$sid" label.color="$PURE_WHITE"
  fi
done
