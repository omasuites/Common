# Common

The Common configs for Fristad: a files-only scratch OCI layer consumed by the image factory at build time.

- `system_files/`: the layer content. See [system_files/README.md](system_files/README.md).
- `docs/consuming.md`: how downstream images copy from the layer.
- `scripts/validate-tree.sh`: checks placement rules.

## CI

`scripts/` holds the checks; `.github/workflows/ci.yml` runs them.
Blocking: tree validator, exec bits, secrets/branding policy, layer build + contract test.
Warn + one deduplicated issue: shellcheck, shfmt, qmllint, config and list parsing.
Publishing: `publish.yml` (testing only, from main, cosign-signed), `promote.yml` (retag to stable).
