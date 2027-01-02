#!/usr/bin/env bash
# Behavioural test of the hook runner against a temp HOME. Not a VM proof.
# Covers: fresh user, existing user with a pristine old default, user-edited file,
# apply-once, failing hook does not block later hooks, timeout, forced reapply with backup.
set -uo pipefail
cd "$(dirname "$0")/.."
RUNNER=$PWD/system_files/shared/usr/libexec/fristad/hook-runner
LIBDIR=$PWD/system_files/shared/usr/libexec/fristad
fail=0
ok()   { echo "ok   - $1"; }
bad()  { echo "FAIL - $1" >&2; fail=1; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export FRISTAD_HOOKS_ROOT=$T/hooks FRISTAD_DEFAULTS_DIR=$T/defaults FRISTAD_HOOK_LIBDIR=$LIBDIR FRISTAD_HOOK_TIMEOUT=2
mkdir -p "$T/hooks/user" "$T/defaults"
printf 'color=new\n' >"$T/defaults/app.conf"
OLD=$(printf 'color=old\n' | sha256sum | cut -d' ' -f1)

cat >"$T/hooks/user/0001-app-color.sh" <<HOOK
#!/usr/bin/env bash
. "\$FRISTAD_HOOK_LIB"
fristad_install_default "\$FRISTAD_DEFAULTS_DIR/app.conf" "\$HOME/.config/app.conf" $OLD
HOOK
cat >"$T/hooks/user/0002-fails.sh" <<'HOOK'
#!/usr/bin/env bash
echo boom; exit 3
HOOK
cat >"$T/hooks/user/0003-after-failure.sh" <<'HOOK'
#!/usr/bin/env bash
touch "$HOME/after-failure-ran"
HOOK
cat >"$T/hooks/user/0004-hangs.sh" <<'HOOK'
#!/usr/bin/env bash
sleep 30
HOOK
chmod +x "$T"/hooks/user/*.sh
echo 'not a hook' >"$T/hooks/user/notes.txt"

run() { HOME=$1 XDG_STATE_HOME=$1/.local/state "$RUNNER" "${@:2}" 2>/dev/null; }

# 1. fresh user: skel already carries the new default
H1=$T/fresh; mkdir -p "$H1/.config"; cp "$T/defaults/app.conf" "$H1/.config/app.conf"
run "$H1" run user; rc=$?
check "runner exits 0 even with failing and hanging hooks" "[ $rc -eq 0 ]"
check "fresh user: file unchanged" "[ \"\$(cat $H1/.config/app.conf)\" = color=new ]"
check "later hook runs after a failing one" "[ -e $H1/after-failure-ran ]"
check "failed hook is recorded failed" "grep -q status=failed $H1/.local/state/fristad/hooks/user/applied/0002-fails.sh"
check "hanging hook is killed and recorded failed" "grep -q status=failed $H1/.local/state/fristad/hooks/user/applied/0004-hangs.sh"
check "non-hook file is ignored" "[ ! -e $H1/.local/state/fristad/hooks/user/applied/notes.txt ]"

# 2. existing user with the pristine old default: updated
H2=$T/existing; mkdir -p "$H2/.config"; printf 'color=old\n' >"$H2/.config/app.conf"
run "$H2" run user
check "existing user: unedited old default is updated" "[ \"\$(cat $H2/.config/app.conf)\" = color=new ]"

# 3. edited file: untouched
H3=$T/edited; mkdir -p "$H3/.config"; printf 'color=mine\n' >"$H3/.config/app.conf"
run "$H3" run user
check "edited file is untouched" "[ \"\$(cat $H3/.config/app.conf)\" = color=mine ]"
check "edited file: hook still recorded ok" "grep -q status=ok $H3/.local/state/fristad/hooks/user/applied/0001-app-color.sh"
check "edited file: log says kept" "grep -q 'kept .*you edited it' $H3/.local/state/fristad/hooks/user/hooks.log"

# 4. apply once: second run does not re-run ok hooks
printf 'color=old\n' >"$H2/.config/app.conf"
run "$H2" run user
check "applied hook is not run again" "[ \"\$(cat $H2/.config/app.conf)\" = color=old ]"

# 5. give up after max tries
for _ in 1 2 3; do FRISTAD_HOOK_MAX_TRIES=3 run "$H1" run user; done
check "failing hook stops being retried after max tries" "[ \$(sed -n 's/^attempts=//p' $H1/.local/state/fristad/hooks/user/applied/0002-fails.sh) -eq 3 ]"

# 6. forced reapply backs up an edited file, then replaces it
run "$H3" reapply user 0001-app-color.sh; rc=$?
check "reapply succeeds" "[ $rc -eq 0 ]"
check "reapply replaces the edited file" "[ \"\$(cat $H3/.config/app.conf)\" = color=new ]"
check "reapply leaves a backup of the edit" "grep -rq color=mine $H3/.local/state/fristad/hooks/user/backups"

# 7. list
out=$(run "$H3" list user)
check "list shows states" "echo \"\$out\" | grep -q '0001-app-color.sh.*ok'"

# 8. unknown hook id is an error
run "$H3" reapply user 9999-nope.sh; check "reapply of unknown hook fails" "[ $? -ne 0 ]"

[ "$fail" -eq 0 ] && echo "hooks OK"
exit "$fail"
