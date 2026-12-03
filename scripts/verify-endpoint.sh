#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <load-balancer-ip-or-app-url>" >&2
  exit 2
fi

endpoint="${1%/}"
if [[ "$endpoint" != http://* && "$endpoint" != https://* ]]; then
  endpoint="http://${endpoint}"
fi

echo "Checking health endpoint: ${endpoint}/health"
curl --fail --show-error --silent "${endpoint}/health"
echo

echo "Checking task API: ${endpoint}/tasks"
curl --fail --show-error --silent "${endpoint}/tasks"
echo
