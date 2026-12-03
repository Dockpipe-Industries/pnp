#!/usr/bin/env bash
set -euo pipefail

scripts=workflows/check/assets/scripts
watchdog="$scripts/run-timed-check.py"

python3 "$watchdog" --budget-ms 3000 --timeout-seconds 5 workflow-schema -- \
  dockpipe workflow validate workflows/check/config.yml

python3 "$watchdog" --budget-ms 2000 --timeout-seconds 4 net-201-fixture-integrity -- \
  jq --exit-status --slurp --from-file "$scripts/net-201-fixture.jq" \
    docs/specs/fixtures/net-201-control.json
