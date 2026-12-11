#!/usr/bin/env bash
set -euo pipefail

PROFILE="${1:-default}"
REPO="${2:-DucThinhIsMeX/online-boutique-app}"
CREDENTIALS_FILE="${HOME}/.aws/credentials"

command -v gh >/dev/null 2>&1 || { echo "ERROR: GitHub CLI (gh) is required."; exit 1; }
[[ -f "${CREDENTIALS_FILE}" ]] || { echo "ERROR: AWS credentials file not found at ${CREDENTIALS_FILE}"; exit 1; }

extract_key() {
  local key_name="$1"
  awk -v prof="[${PROFILE}]" -v key="${key_name}" '
    $0 == prof { in_sec=1; next }
    /^\[/ { in_sec=0 }
    in_sec && $0 ~ "^[[:space:]]*" key "[[:space:]]*=" {
      sub("^[^=]*=[[:space:]]*", "", $0)
      gsub(/[[:space:]]+$/, "", $0)
      print $0
      exit
    }
  ' "${CREDENTIALS_FILE}"
}

AWS_ACCESS_KEY_ID="$(extract_key aws_access_key_id)"
AWS_SECRET_ACCESS_KEY="$(extract_key aws_secret_access_key)"
AWS_SESSION_TOKEN="$(extract_key aws_session_token)"

if [[ -z "${AWS_ACCESS_KEY_ID}" || -z "${AWS_SECRET_ACCESS_KEY}" || -z "${AWS_SESSION_TOKEN}" ]]; then
  echo "ERROR: Missing aws_access_key_id, aws_secret_access_key, or aws_session_token in [${PROFILE}] of ${CREDENTIALS_FILE}"
  exit 1
fi

echo "==> Syncing AWS Learner Lab secrets from [${PROFILE}] to GitHub repo ${REPO}..."
printf "%s" "${AWS_ACCESS_KEY_ID}"     | gh secret set AWS_ACCESS_KEY_ID     --repo "${REPO}"
printf "%s" "${AWS_SECRET_ACCESS_KEY}" | gh secret set AWS_SECRET_ACCESS_KEY --repo "${REPO}"
printf "%s" "${AWS_SESSION_TOKEN}"     | gh secret set AWS_SESSION_TOKEN     --repo "${REPO}"

echo "==> Successfully updated AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, AWS_SESSION_TOKEN on ${REPO}!"
