# Omarchy Build Refactor

A development copy of the [Omarchy](https://github.com/omacom/omarchy) build and
install system (version `4.0.0.alpha`), kept for testing a small refactor
without touching the root-owned `/usr/share/omarchy` installation.

## What changed

Only `install/helpers/flush-packages.sh` differs from the system copy. The
inline root/non-root branch around `systemctl enable` was replaced with the
existing `as_root` helper defined in `install/helpers/as-root.sh`. Service
de-duplication, queue truncation, and runtime behavior are unchanged.

See [CHANGES.md](CHANGES.md) for the full description and validation steps.

## Layout

- `bin/` — Omarchy command wrappers (symlinks to `/usr/bin/omarchy*` in the
  installed system).
- `config/` — default user configuration templates.
- `default/` — default themes, configs, and helper resources.
- `etc-overrides/` — system configuration overrides.
- `install/` — installer and provisioning scripts.
- `tests/validate-flush-packages-refactor.sh` — focused differential test for
  the `flush-packages.sh` refactor.
- `version` — upstream version of the copied files.

## Validation

```bash
bash -n install/helpers/flush-packages.sh install/helpers/as-root.sh
bash tests/validate-flush-packages-refactor.sh
find install bin -type f -name '*.sh' -exec bash -n {} +
```

## How to apply to an installed system

As root, copy only the changed helper back into place:

```bash
sudo install -m 0644 \
  "$(pwd)/install/helpers/flush-packages.sh" \
  /usr/share/omarchy/install/helpers/flush-packages.sh
bash -n /usr/share/omarchy/install/helpers/flush-packages.sh
```

## License

The contents are derived from Omarchy and licensed under the MIT License.
See [LICENSE](LICENSE) (Copyright (c) David Heinemeier Hansson).
