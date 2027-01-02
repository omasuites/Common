# Consuming the Common layer

Common is a scratch OCI image that holds files only. It never runs. The image
factory copies files out of it at build time.

## Layer-root contract

Decision: consumers **copy subtrees**, not an assembled root.

| Path in the layer | Copy to | Who |
|---|---|---|
| `/system_files/shared/` | `/` | every image, including headless |
| `/system_files/fristad/` | `/` | desktop image only, after `shared/` |

Reason: a server image must be able to take `shared/` without also taking the
desktop shell and themes. An assembled root (`COPY / /`) would force one variant.

```dockerfile
COPY --from=ghcr.io/omasuites/common@sha256:<digest> /system_files/shared/ /
COPY --from=ghcr.io/omasuites/common@sha256:<digest> /system_files/fristad/ /
```

Paths inside each subtree are final image paths. Nothing is translated.

## What the image must provide

The layer ships files only. The consuming image must install:

- `just`, for `/usr/bin/ujust`;
- the desktop packages the `fristad/` commands and shell call (Hyprland, Quickshell, greetd, ...);
- a valid `/etc/containers/policy.json`. Fristad's current one has a `"comment"` key, which makes the
  policy invalid and stops `bootc install` (`Unknown key "comment"`).

And run `systemctl preset-all` and `systemctl --global preset-all` so the layer's presets take effect.

## Channels and pinning

- `ghcr.io/omasuites/common:testing` is built by CI from green `main`.
- `ghcr.io/omasuites/common:stable` is never built. The promote workflow retags a
  `:testing` digest that was already published and signed. Same digest, no rebuild.
- A `testing` image consumes Common `:testing`; a `stable` image consumes Common `:stable`.
- Tags move. Consumers pin the **digest** and record which channel it came from.

## Verify before COPY

```sh
cosign verify ghcr.io/omasuites/common@sha256:<digest> \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity https://github.com/omasuites/Common/.github/workflows/publish.yml@refs/heads/main
```

Do not `COPY` from a digest that fails verification. The layer also carries an SBOM
and max-mode provenance attestation from the build.

## Visibility

GHCR creates new packages as private. Downstream builds outside this org, and anonymous pulls, need the
package set to public once in the package settings (Package settings, Change visibility). The workflow
token cannot change visibility. Public is one-way in practice: anything published while public can have
been pulled.

## Breaking changes

A consumer-visible break is any of: a documented path under `/system_files/` moves or
disappears, a file's mode changes (for example `usr/bin` no longer executable), or
`shared/` starts requiring `fristad/`. `scripts/contract-test.sh` pins the layout in CI.

## Open

- Promotion criteria (green + soak + manual override vs manual only). Today promotion is manual.
- Retention: how many old digests to keep for downstream rollback.
