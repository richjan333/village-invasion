#!/bin/bash
# Delegating work to Hermes profiles (one-shot, prints only the answer):
#   tools/hermes.sh planner "<prompt>"   -> profile terra-planner (gpt-5.6-terra, paid): plans, reviews, hard reasoning
#   tools/hermes.sh worker  "<prompt>"   -> profile worker (paid deepseek-v4.1-flash via nous, its own config): code writing, mechanical / bulk tasks
# The profiles run in their own working directory, so ALWAYS use absolute paths in the prompt (repo: /mnt/disk3/ai/projekty/richard).
role=${1:?planner|worker}; shift
case "$role" in
	planner) exec hermes -p terra-planner -z "$*" ;;
	worker)  exec hermes -p worker -z "$*" ;;
	*) echo "unknown role $role" >&2; exit 2 ;;
esac
