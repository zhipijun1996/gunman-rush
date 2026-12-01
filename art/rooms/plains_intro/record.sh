#!/usr/bin/env bash
# Keep the established room/output arguments on the current production recorder.
set -euo pipefail
case "${1-}" in
  P03) exec bash "$(dirname "$0")/../P03/record.sh" "$@" ;;
  P04|P05) exec bash "$(dirname "$0")/../$1/record.sh" "${2:?Specify an output directory}" ;;
esac
exec bash "$(dirname "$0")/v29/record.sh" "$@"
