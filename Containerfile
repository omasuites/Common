# Files-only layer. Never runs. Assembles system_files/ with no package installs
# and no network fetches. If a fetched artifact is ever needed it must be pinned
# by digest/checksum and verified in a prior stage, never copied unchecked.
FROM scratch
COPY system_files/ /system_files/
