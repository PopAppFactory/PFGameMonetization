#!/usr/bin/env bash
# Every Swift file in the repository starts with the FabFun header that
# AGENTS.md ("Licence") gives. Package.swift and Package@swift-*.swift start
# with their tools-version line, a blank line, and then the header.
set -euo pipefail
cd "$(dirname "$0")/.."

line1='^// Copyright \(c\) [0-9]{4} FabFun KVK 92807224\. All rights reserved\.$'
line2='^// Proprietary; see LICENSE in the repository root\.$'

status=0
while IFS= read -r -d '' file; do
  case "$(basename "$file")" in
    Package.swift | Package@swift-*.swift) start=3 ;;
    *) start=1 ;;
  esac
  first=$(sed -n "${start}p" "$file")
  second=$(sed -n "$((start + 1))p" "$file")
  if ! [[ "$first" =~ $line1 && "$second" =~ $line2 ]]; then
    echo "FAIL: $file lacks the FabFun header at line $start (AGENTS.md, \"Licence\")." >&2
    status=1
  fi
done < <(find . -name '*.swift' \
  -not -path './.build/*' -not -path './.claude/*' -not -path './.swiftpm/*' \
  -not -path '*/DerivedData/*' -not -path '*/.build/*' -print0)

if [ "$status" -eq 0 ]; then
  echo "OK: every Swift file carries the FabFun header"
fi
exit "$status"
