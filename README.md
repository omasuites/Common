# Common

The Common configs for Fristad: a files-only scratch OCI layer consumed by the image factory at build time.

- `system_files/`: the layer content. See [system_files/README.md](system_files/README.md).
- `docs/consuming.md`: how downstream images copy from the layer.
- `scripts/validate-tree.sh`: checks placement rules.

## CI

`scripts/` holds the checks; `.github/workflows/ci.yml` runs them.
Blocking: tree validator, exec bits, secrets/branding policy, pinned-dependency check, layer build + contract test.
Warn + one deduplicated issue: shellcheck, shfmt, qmllint, config and list parsing.
Publishing: `publish.yml` (testing only, from main, cosign-signed), `promote.yml` (retag to stable).

## License

Content copied from Fristad is MIT (`LICENSE-MIT`, attribution in `NOTICE`). Files written in this repo
are Apache-2.0 (`LICENSE`). Both ship inside the layer at `shared/usr/share/licenses/fristad-common/`.

## Dependencies

`renovate.json` manages everything CI installs (the Go toolchain and shfmt come from the local action `.github/actions/setup-go-tools`): GitHub Actions (pinned by commit SHA), container bases in
`Containerfile*`, and tool versions declared as `# renovate: datasource=... depName=...` above a
`NAME_VERSION:` line in a workflow. `scripts/check-pins.sh` fails CI on an unpinned action, a floating
`@latest`/`:latest`, or an unpinned `FROM`. Bumps to actions that sign or push (cosign, docker login/build)
need human review; the rest automerge on green.
