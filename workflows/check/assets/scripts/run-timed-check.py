#!/usr/bin/env python3
"""Run one CI check with an elapsed-time assertion and a process watchdog."""

import argparse
import subprocess
import sys
import time


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--budget-ms", required=True, type=int)
    parser.add_argument("--timeout-seconds", required=True, type=int)
    parser.add_argument("name")
    parser.add_argument("command", nargs=argparse.REMAINDER)
    args = parser.parse_args()

    if not args.command:
        parser.error("a check command is required")
    if not 0 < args.budget_ms < args.timeout_seconds * 1000:
        parser.error("the elapsed budget must be positive and below the watchdog timeout")

    started = time.monotonic_ns()
    result = subprocess.run(
        ["timeout", "--kill-after=1s", f"{args.timeout_seconds}s", *args.command],
        check=False,
    )
    elapsed_ms = (time.monotonic_ns() - started) / 1_000_000

    if result.returncode in (124, 137):
        outcome = f"watchdog expired or killed the command ({result.returncode})"
    elif result.returncode:
        outcome = f"assertion failed (exit {result.returncode})"
    elif elapsed_ms > args.budget_ms:
        outcome = "elapsed budget exceeded"
    else:
        outcome = "passed"

    print(
        f"{args.name}: {outcome} in {elapsed_ms:.1f} ms "
        f"(budget {args.budget_ms} ms, watchdog {args.timeout_seconds} s)",
        file=sys.stdout if outcome == "passed" else sys.stderr,
    )
    return 0 if outcome == "passed" else 1


if __name__ == "__main__":
    sys.exit(main())
