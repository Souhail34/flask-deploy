#!/bin/bash
# ------------------------------------------------------------
# e2e_shared_db.sh - bewijst dat de venv-app en de Docker-app
# dezelfde database gebruiken:
#   signup via de venv-app (8443)  -> login via de Docker-app (8444)
#   signup via de Docker-app (8444) -> login via de venv-app (8443)
# ------------------------------------------------------------
SERVER="${SERVER:-10.10.20.1}"
VENV="${VENV_URL:-https://$SERVER:8443}"
DOCK="${DOCKER_URL:-https://$SERVER:8444}"
U1="venv_$(date +%s)"; U2="docker_$(date +%s)"; P="Test123!"
OK=0; FAIL=0
check() { local name="$1" expect="$2"; shift 2
    if curl -sk --max-time 10 "$@" | grep -q "$expect"; then echo "  [OK]   $name"; OK=$((OK+1))
    else echo "  [FOUT] $name"; FAIL=$((FAIL+1)); fi; }

echo "=== Gedeelde database: venv ($VENV) <-> Docker ($DOCK)"
check "signup $U1 via venv"    "V2 signup successful" -X POST -d "username=$U1&password=$P" "$VENV/signup/v2"
check "login  $U1 via Docker"  "V2 login successful"  -X POST -d "username=$U1&password=$P" "$DOCK/login/v2"
check "signup $U2 via Docker"  "V2 signup successful" -X POST -d "username=$U2&password=$P" "$DOCK/signup/v2"
check "login  $U2 via venv"    "V2 login successful"  -X POST -d "username=$U2&password=$P" "$VENV/login/v2"
echo "=== Resultaat: $OK OK, $FAIL FOUT"
[ "$FAIL" -eq 0 ]
