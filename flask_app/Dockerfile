# Docker-image voor flask_app (datum/tijd, kaart, weer)
# Bouwen vanuit de root van de repo:
#   docker build -f flask_app/Dockerfile -t flask_app:latest .
FROM python:3.12-alpine
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY flask_app/ .
EXPOSE 5050
CMD ["python", "app.py"]
