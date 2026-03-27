#\!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

echo "//nolint:ireturn positions before:"
grep -n 'nolint:ireturn' search/search.go | head -3 | sed 's/^/  /'
echo ""

echo "Step 1: Clean golangci-lint cache and populate..."
golangci-lint cache clean >/dev/null 2>&1
golangci-lint run --allow-parallel-runners --fix ./... >/dev/null 2>&1 || true
echo "  Done."
echo ""

echo "Step 2: Add 3 blank lines at top of search/search.go..."
for i in 1 2 3; do sed -i '1s/^/\n/' search/search.go; done
echo "  //nolint:ireturn positions after:"
grep -n 'nolint:ireturn' search/search.go | head -3 | sed 's/^/    /'
echo ""

echo "Step 3: Run golangci-lint..."
RESULT=$(golangci-lint run --allow-parallel-runners ./... 2>&1 || true)
IRETURN=$(echo "$RESULT" | grep 'ireturn' | grep -v '^\*' | grep -v 'nolintlint' || true)
COUNT=$(echo "$IRETURN" | grep -c 'ireturn' 2>/dev/null || true)
echo ""
if [ "$COUNT" -gt 0 ]; then
  echo "BUG REPRODUCED: $COUNT ireturn issue(s) despite //nolint:ireturn"
  echo "$IRETURN" | sed 's/^/  /'
  echo ""
  echo "Step 4: Verify cache clean fixes it..."
  golangci-lint cache clean >/dev/null 2>&1
  R2=$(golangci-lint run --allow-parallel-runners ./... 2>&1 || true)
  C2=$(echo "$R2" | grep 'ireturn' | grep -v '^\*' | grep -v 'nolintlint' | grep -c 'ireturn' 2>/dev/null || true)
  echo "  After cache clean: $C2 ireturn issues"
else
  echo "NOT REPRODUCED"
fi
echo ""
git checkout -- search/search.go 2>/dev/null
echo "Files restored."
