#!/usr/bin/env bash
# Blocking: secrets/PII patterns, leftover upstream branding, asset policy.
# Allowed branding mentions (license notices) are listed in scripts/branding-allow.txt,
# one path per line, relative to the repo root.
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0
err() { echo "ERROR: $*" >&2; fail=1; }

mapfile -t files < <(git ls-files system_files | grep -vE '(^|/)(\.gitkeep)$' || true)
[ "${#files[@]}" -gt 0 ] || { echo "policy OK (no files)"; exit 0; }

secret_re='-----BEGIN (RSA |EC |OPENSSH |DSA |PGP )?PRIVATE KEY-----|ghp_[A-Za-z0-9]{36}|gho_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{50,}|AKIA[0-9A-Z]{16}|xox[baprs]-[A-Za-z0-9-]{10,}|sk-[A-Za-z0-9]{32,}|(password|passwd|secret|api[_-]?key|token)[[:space:]]*[=:][[:space:]]*['"'"'"][^'"'"'"]{8,}'
if grep -IlEi -e "$secret_re" -- "${files[@]}" 2>/dev/null | grep . >&2; then
  err "possible secret in the files above"
fi
if printf '%s\n' "${files[@]}" | grep -E '(^|/)(id_rsa|id_ed25519|.*\.pem|.*\.key|\.env|\.netrc|credentials\.json)$' >&2; then
  err "credential-like filename above"
fi

allow=scripts/branding-allow.txt
brand_re='omarchy|basecamp|DHH|(^|[^a-z])oma-'
while IFS= read -r f; do
  [ -f "$allow" ] && grep -qxF -- "$f" "$allow" && continue
  err "upstream branding in path or content: $f"
done < <(
  { printf '%s\n' "${files[@]}" | grep -iE "$brand_re" || true
    grep -IlE -i -e "$brand_re" -- "${files[@]}" 2>/dev/null || true; } | sort -u)

[ "$fail" -eq 0 ] && echo "policy OK"
exit "$fail"
