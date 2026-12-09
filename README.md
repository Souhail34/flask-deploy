# flask-deploy

Automated deployment van twee Flask-apps naar een Linux-server in CML (venv-aanpak).

| App | Poort server | Poort buiten (router-1) | Inhoud |
|-----|-------------|-------------------------|--------|
| flask_app | 5050 (HTTP) | 8080 | datum/tijd, kaart, actueel weer |
| flask_app_login | 5555 (HTTPS) | 8443 | signup/login v1 (plain) en v2 (hash) |

## Structuur
- `flask_app/`, `flask_app_login/`: de applicaties
- `requirements.txt`: Python-afhankelijkheden (flask)
- `scripts/prepare_server.sh`: server klaarmaken (controle software, mappen, certificaat)
- `scripts/deploy.sh`: venv + installatie + systemd-services op de server
- `scripts/deploy_from_labvm.sh`: volledige deployment met één commando vanaf de LABVM
- `scripts/e2e_test.sh`: end-to-end test van buitenaf
- `network/router1_nat.txt`: NAT en port forwarding op router-1

## Gebruik (vanaf LABVM, VPN naar sandbox actief)
```bash
export REPO_URL=https://github.com/<gebruiker>/flask-deploy.git
bash scripts/deploy_from_labvm.sh
bash scripts/e2e_test.sh
```

De server in de sandbox heeft geen internet. Daarom haalt de LABVM de code van GitHub
en downloadt Flask als wheels, en stuurt alles via SSH (router-1 poort 2222) naar de server.
De browser van de client haalt de kaart en het weer zelf op (Leaflet + Open-Meteo).
