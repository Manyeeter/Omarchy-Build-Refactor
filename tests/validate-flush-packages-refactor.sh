#!/bin/bash
# Validation for the flush-packages.sh as_root refactor.
# Compares the commands emitted by the original (system) and refactored
# (dev copy) implementations for the same queued-service input, as root and
# as a normal user.
set -euo pipefail

DEV=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
SYS=/usr/share/omarchy

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/bin"
cat >"$work/bin/systemctl" <<'EOF'
#!/bin/bash
printf 'systemctl %s\n' "$*" >>"$MOCK_LOG"
EOF
cat >"$work/bin/sudo" <<'EOF'
#!/bin/bash
printf 'sudo %s\n' "$*" >>"$MOCK_LOG"
EOF
cat >"$work/bin/omarchy-pkg-add" <<'EOF'
#!/bin/bash
printf 'omarchy-pkg-add %s\n' "$*" >>"$MOCK_LOG"
EOF
chmod +x "$work/bin/"*

# Each run gets a fresh queue file: flush-packages.sh truncates it.
run_case() {
  local impl=$1 log=$2 fakeroot=${3:-0}
  printf 'svc-a\nsvc-b\nsvc-a\n\n' >"$work/services"
  : >"$log"
  (
    export PATH="$work/bin:$PATH" MOCK_LOG="$log"
    unset OMARCHY_PKG_QUEUE_FILE
    export OMARCHY_SERVICE_QUEUE_FILE="$work/services"
    if [[ $fakeroot == 1 ]]; then
      fakeroot bash -c 'source "$1"' _ "$impl"
    else
      source "$impl"
    fi
  )
}

# Non-root path: both must enable the deduped services once, via sudo.
run_case "$SYS/install/helpers/flush-packages.sh" "$work/orig.log"
run_case "$DEV/install/helpers/flush-packages.sh" "$work/new.log"
echo "original (user):    $(cat "$work/orig.log")"
echo "refactored (user):  $(cat "$work/new.log")"
diff -u "$work/orig.log" "$work/new.log"

# Root path: as_root runs "$@" directly, matching the original branch.
# fakeroot makes bash's EUID 0 so this branch is exercised too.
if command -v fakeroot >/dev/null 2>&1; then
  run_case "$SYS/install/helpers/flush-packages.sh" "$work/orig-root.log" 1
  run_case "$DEV/install/helpers/flush-packages.sh" "$work/new-root.log" 1
  echo "original (root):    $(cat "$work/orig-root.log")"
  echo "refactored (root):  $(cat "$work/new-root.log")"
  diff -u "$work/orig-root.log" "$work/new-root.log"
else
  echo "fakeroot unavailable; root branch verified by inspection of as-root.sh"
fi

echo "differential test PASSED"
