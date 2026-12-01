#!/usr/bin/env bash
# Keep the established room/output arguments on the current production recorder.
set -euo pipefail
case "${1-}" in
  P03|P04) exec bash "$(dirname "$0")/../P03/record.sh" "$@" ;;
esac
exec bash "$(dirname "$0")/v29/record.sh" "$@"
