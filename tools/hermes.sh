#!/bin/bash
# Delegating work to Hermes profiles (one-shot, prints only the answer):
#   tools/hermes.sh planner "<prompt>"   -> profile terra-planner (gpt-5.6-terra, paid): plans, reviews, hard reasoning
#   tools/hermes.sh worker  "<prompt>"   -> profile worker with openrouter/free (free): mechanical / bulk tasks (the profile's own model, stealth/space-bunny-alpha, is gone: 404)
# The profiles run in their own working directory, so ALWAYS use absolute paths in the prompt (repo: /mnt/disk3/ai/projekty/richard).
role=${1:?planner|worker}; shift
case "$role" in
	planner) exec hermes -p terra-planner -z "$*" ;;
	worker)  exec hermes -p worker --provider openrouter -m openrouter/free -z "$*" ;;
	*) echo "unknown role $role" >&2; exit 2 ;;
esac
