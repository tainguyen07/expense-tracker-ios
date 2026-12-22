#!/bin/bash
cd "$CLAUDE_PROJECT_DIR" || exit 0

# Claude Code sets this after a blocked stop. Blocking again would loop forever.
[ "$(jq -r '.stop_hook_active')" = true ] && exit 0
[ -z "$(git status --porcelain -- '*.swift')" ] && exit 0

report=$(scripts/check.sh) && exit 0
echo "$report" >&2
exit 2
