# Files-only layer. Never runs. Assembles system_files/ with no package installs
# and no network fetches. If a fetched artifact is ever needed it must be pinned
# by digest/checksum and verified in a prior stage, never copied unchecked.
FROM scratch
# Links the GHCR package to this repo (permissions, README, package page).
LABEL org.opencontainers.image.source="https://github.com/omasuites/Common" \
      org.opencontainers.image.description="Fristad common layer: files-only scratch image copied by the image factory at build time" \
      org.opencontainers.image.licenses="MIT AND Apache-2.0"
COPY system_files/ /system_files/
