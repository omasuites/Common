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

## Not yet defined

Publishing, digest pinning, channel matching and cosign verification are
added with the publish workflow (issue #7).
