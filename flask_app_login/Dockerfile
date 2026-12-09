# Docker-image voor flask_app_login (signup/login, HTTPS)
# Bouwen vanuit de root van de repo:
#   docker build -f flask_app_login/Dockerfile -t flask_app_login:latest .
# De database (user.db) en het certificaat (cert.pem, key.pem) staan in /data.
# Die map wordt bij het starten gekoppeld aan een map op de server (volume),
# zodat de gebruikers bewaard blijven als de container vervangen wordt.
FROM python:3.12-alpine
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY flask_app_login/ .
RUN mkdir -p /data
WORKDIR /data
VOLUME /data
EXPOSE 5555
CMD ["python", "/app/app.py"]
