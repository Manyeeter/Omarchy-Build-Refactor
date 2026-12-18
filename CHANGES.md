# Omarchy build/install system — refactor (dev copy)

This directory is a **dev copy** of the Omarchy build/install system from
`/usr/share/omarchy` (version 4.0.0.alpha). It is intentionally *not* installed
in place: `/usr/share/omarchy` is root-owned system data and the task notes
forbid overwriting it without explicit authorization.

Copied for context: `install/`, `bin/`, `default/`, `etc-overrides/`, `config/`,
`version`. Scripts keep their original relative layout.

## Refactor: reuse `as_root` in `install/helpers/flush-packages.sh`

The service-queue step had its own inline root/non-root branch:

```bash
if (( EUID == 0 )); then
  systemctl enable "${services[@]}"
else
  sudo systemctl enable "${services[@]}"
fi
```

`install/helpers/as-root.sh` already defines exactly this behaviour in the
`as_root` helper, and `install/helpers/browser-policy.sh` uses it. The branch is
replaced with:

```bash
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/as-root.sh"
...
as_root systemctl enable "${services[@]}"
```

### Invariants preserved
- Root: `systemctl enable "${services[@]}"` (unchanged).
- Non-root: `sudo systemctl enable "${services[@]}"` (unchanged).
- Service de-duplication and queue truncation are untouched.
- No new files, paths, or environment variables at runtime; behaviour is
  identical, only the duplicated privilege check is removed.

## How to apply to the real system

As root, copy the single changed helper back into place and verify:

```bash
sudo install -m 0644 \
  "/home/manyeeter/Projects/System/Omarchy Build Refactor/install/helpers/flush-packages.sh" \
  /usr/share/omarchy/install/helpers/flush-packages.sh
bash -n /usr/share/omarchy/install/helpers/flush-packages.sh
```

No other files from this dev copy are required to apply the refactor.

## Validation

Run the focused differential test (compares original vs refactored command
emission with mocked `systemctl`/`sudo`) and a syntax sweep:

```bash
bash -n install/helpers/flush-packages.sh install/helpers/as-root.sh
bash tests/validate-flush-packages-refactor.sh
find install bin -type f -name '*.sh' -exec bash -n {} +
```
