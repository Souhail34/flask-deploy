window.addEventListener("load", function () {
    var div = document.getElementById("map");
    var lat = parseFloat(div.dataset.lat);
    var lon = parseFloat(div.dataset.lon);

    // Kaart (Leaflet + OpenStreetMap)
    var map = L.map("map").setView([lat, lon], 12);
    L.tileLayer("https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png", {
        maxZoom: 19,
        attribution: "&copy; OpenStreetMap contributors"
    }).addTo(map);
    L.marker([lat, lon]).addTo(map).bindPopup(div.dataset.popup).openPopup();

    // Actueel weer (Open-Meteo)
    var url = "https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon +
        "&current=temperature_2m,relative_humidity_2m,wind_speed_10m&timezone=Europe%2FBrussels";
    fetch(url)
        .then(function (r) { return r.json(); })
        .then(function (d) {
            document.getElementById("temp").textContent = d.current.temperature_2m;
            document.getElementById("hum").textContent = d.current.relative_humidity_2m;
            document.getElementById("wind").textContent = d.current.wind_speed_10m;
        })
        .catch(function () {
            document.getElementById("temp").textContent = "niet beschikbaar";
        });
});
