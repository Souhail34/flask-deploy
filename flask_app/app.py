# flask_app: datum/tijd, landkaart en actueel weerbericht
# Het weer en de kaart worden door de browser van de client opgehaald,
# zodat de server zelf geen internet nodig heeft.
from flask import Flask, render_template, request
import datetime
import socket

app = Flask(__name__)

STAD = "ostende"
LAT = 51.2154
LON = 2.9286

@app.route("/")
def main():
    return render_template(
        "index.html",
        stad=STAD, lat=LAT, lon=LON,
        server=socket.gethostname(),
        datetime_now=datetime.datetime.now().strftime("%d-%m-%Y %H:%M:%S"),
    )

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5050)
