#!/bin/bash
# ------------------------------------------------------------
# e2e_test.sh  -  draait op de LABVM of op een externe client
# Test beide apps van buitenaf, via de NAT-poorten van router-1.
# ------------------------------------------------------------
SERVER="${SERVER:-10.10.20.1}"
URL1="${URL1:-http://$SERVER:8080}"
URL2="${URL2:-https://$SERVER:8443}"
USER="e2e_$(date +%s)"
PASS="Test123!"
OK=0; FAIL=0

check() {   # check "omschrijving" "verwachte tekst" curl-argumenten...
    local name="$1" expect="$2"; shift 2
    local out
    out=$(curl -sk --max-time 10 "$@")
    if echo "$out" | grep -q "$expect"; then
        echo "  [OK]   $name"; OK=$((OK+1))
    else
        echo "  [FOUT] $name  (verwacht: '$expect')"; FAIL=$((FAIL+1))
    fi
}

echo "=== flask_app via $URL1"
check "homepagina bereikbaar"    "Served by"       "$URL1/"
check "datum en tijd aanwezig"   "Date and time"   "$URL1/"
check "kaart aanwezig"           'id="map"'        "$URL1/"
check "javascript aanwezig"      "Open-Meteo"      "$URL1/static/app.js"

echo "=== flask_app_login via $URL2 (HTTPS)"
check "homepagina bereikbaar"    "Served by"                 "$URL2/"
check "signup v2 formulier"      "password"                  "$URL2/signup/v2"
check "signup v2 nieuwe user"    "V2 signup successful"      -X POST -d "username=$USER&password=$PASS" "$URL2/signup/v2"
check "login v2 juist wachtwoord" "V2 login successful"      -X POST -d "username=$USER&password=$PASS" "$URL2/login/v2"
check "login v2 fout wachtwoord" "Invalid username"          -X POST -d "username=$USER&password=fout" "$URL2/login/v2"
check "admin ziet database"       "SHA-256"                   -X POST -d "username=admin&password=${ADMIN_PASSWORD:-cisco123}" "$URL2/admin"

echo "=== Resultaat: $OK OK, $FAIL FOUT"
[ "$FAIL" -eq 0 ]
