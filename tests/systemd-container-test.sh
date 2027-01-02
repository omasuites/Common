#!/usr/bin/env bash
# Boot systemd in a container with the Common layer copied onto / and check the
# real hook units. Not a VM: no kernel boot and no graphical session, so session
# hooks and the desktop are not covered (see docs/defaults.md).
#
# Needs podman (systemd containers). COMMON_IMAGE: prebuilt layer, else built here.
set -uo pipefail
cd "$(dirname "$0")/.."
name=fristad-systemd-test
img=localhost/fristad-systemd-test
fail=0
ok()  { echo "ok   - $1"; }
bad() { echo "FAIL - $1" >&2; fail=1; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
x() { podman exec "$name" "$@"; }

if [ -z "${COMMON_IMAGE:-}" ]; then
  podman build -q -f Containerfile -t localhost/common-contract . >/dev/null || { echo "layer build failed" >&2; exit 1; }
  COMMON_IMAGE=localhost/common-contract
fi
podman build -q --build-arg COMMON_IMAGE="$COMMON_IMAGE" -t "$img" tests/systemd >/dev/null || { echo "test image build failed" >&2; exit 1; }
podman rm -f "$name" >/dev/null 2>&1
trap 'podman rm -f "$name" >/dev/null 2>&1' EXIT
# CAP_SYS_ADMIN (namespaced; rootless podman cannot grant it on the host) lets
# dbus-broker start, which logind and user managers need.
podman run -d --name "$name" --systemd=always --cap-add=SYS_ADMIN "$img" /usr/lib/systemd/systemd >/dev/null || exit 1

# Wait for boot to settle.
for _ in $(seq 60); do
  s=$(x systemctl is-system-running 2>/dev/null); case "$s" in running|degraded) break ;; esac; sleep 1
done
echo "system state: $s"
[ "$s" = degraded ] && x systemctl --failed --no-legend --plain | sed 's/^/  failed (environment, not asserted): /'

# System scope
check "system hook unit is enabled by preset" "[ \"\$(x systemctl is-enabled fristad-system-hooks.service)\" = enabled ]"
check "system hook unit ran and succeeded" "[ \"\$(x systemctl show -P Result fristad-system-hooks.service)\" = success ] && [ \"\$(x systemctl show -P ExecMainStatus fristad-system-hooks.service)\" = 0 ]"
check "system hook ran as root in system scope" "[ \"\$(x cat /var/lib/fristad-test-system-hook)\" = '0 system' ]"
check "system hook recorded applied" "x grep -q status=ok /var/lib/fristad/hooks/system/applied/0001-test-system.sh"

# Fresh user, created after boot: gets skel, the hook then finds nothing to change.
x useradd -m fresh
check "fresh user gets the default from skel" "[ \"\$(x cat /home/fresh/.config/fristad-test/app.conf)\" = color=new ]"
check "fresh user gets desktop skel configs" "x test -f /home/fresh/.config/hypr/hyprland.lua"

# Start each user's manager (what a login does) and wait for user hooks.
# Start each user's manager through logind, as a login does (linger keeps it up).
for u in fresh existing edited; do x loginctl enable-linger "$u"; done
userstate() { x runuser -u "$1" -- env XDG_RUNTIME_DIR="/run/user/$(x id -u "$1")" systemctl --user "${@:2}"; }
for u in fresh existing edited; do
  for _ in $(seq 60); do
    r=$(userstate "$u" show -P ActiveState fristad-user-hooks.service 2>/dev/null)
    [ "$r" = inactive ] && [ "$(userstate "$u" show -P Result fristad-user-hooks.service 2>/dev/null)" = success ] && \
      [ -n "$(userstate "$u" show -P ExecMainExitTimestamp fristad-user-hooks.service 2>/dev/null)" ] && break
    sleep 1
  done
  check "$u: user hook unit ran and succeeded" "[ \"\$(userstate $u show -P Result fristad-user-hooks.service)\" = success ] && [ -n \"\$(userstate $u show -P ExecMainExitTimestamp fristad-user-hooks.service)\" ]"
  check "$u: hook recorded applied" "x grep -q status=ok /home/$u/.local/state/fristad/hooks/user/applied/0001-test-app-color.sh"
done

check "fresh user: file unchanged" "[ \"\$(x cat /home/fresh/.config/fristad-test/app.conf)\" = color=new ]"
check "existing user: unedited old default updated by hook" "[ \"\$(x cat /home/existing/.config/fristad-test/app.conf)\" = color=new ]"
check "edited user: file untouched" "[ \"\$(x cat /home/edited/.config/fristad-test/app.conf)\" = color=mine ]"
check "edited user: log says kept" "x grep -q 'kept .*you edited it' /home/edited/.local/state/fristad/hooks/user/hooks.log"
check "state files owned by the user" "[ \"\$(x stat -c %U /home/existing/.local/state/fristad/hooks/user/applied/0001-test-app-color.sh)\" = existing ]"

# Reapply via the runner as the edited user: backup, then replace.
x runuser -u edited -- /usr/libexec/fristad/hook-runner reapply user 0001-test-app-color.sh >/dev/null 2>&1
check "reapply replaces the edited file" "[ \"\$(x cat /home/edited/.config/fristad-test/app.conf)\" = color=new ]"
check "reapply kept a backup of the edit" "x grep -rq color=mine /home/edited/.local/state/fristad/hooks/user/backups"

# Session scope: unit enabled, not started (no graphical session in a container).
check "session hook unit is enabled for users" "[ \"\$(userstate existing is-enabled fristad-session-hooks.service)\" = enabled ]"

if [ "$fail" -ne 0 ]; then
  echo "--- journal (hooks)" >&2
  x journalctl --no-pager -u fristad-system-hooks.service >&2
  for u in fresh existing edited; do x journalctl --no-pager _UID="$(x id -u "$u")" -t hook-runner >&2 || true; done
fi
[ "$fail" -eq 0 ] && echo "systemd container OK"
exit "$fail"
