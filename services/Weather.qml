pragma Singleton

import QtQuick
import Quickshell
import qs.config

// The weather of a place, from Open-Meteo. The place is a chosen one, or else about where the
// internet connection is, which GeoJS tells. With neither, nothing is asked.
Singleton {
    id: root

    readonly property bool set: Config.weather.place !== ""
    readonly property bool fahrenheit: Config.weather.unit === "f"
    property var now: null // { temperature, feels, code, day, humidity, wind }, in Celsius and km/h
    property list<var> days: [] // { date, code, most, least, rain }, today first
    property real read: 0 // when
    property bool failed: false
    property var request: null
    readonly property bool ready: set && now !== null

    property real looked: 0 // when it was last tried to find the place
    readonly property bool finding: Config.weather.find && (!set || Config.weather.found)

    property list<var> places: [] // found by search(): { name, about, latitude, longitude }
    property string searched: "" // what "places" are for
    property var hunt: null

    readonly property string temperature: ready ? degrees(now.temperature) : ""
    readonly property string summary: ready ? nameOf(now.code) : ""
    readonly property string icon: ready ? iconOf(now.code, now.day) : "cloud"

    function degrees(celsius: real): string {
        return Math.round(fahrenheit ? celsius * 1.8 + 32 : celsius) + "°";
    }

    function nameOf(code: int): string {
        return ({ 0: "Clear", 1: "Mostly clear", 2: "Partly cloudy", 3: "Cloudy" })[code] ?? (code < 50 ? "Fog" : code < 60 ? "Drizzle" : code < 70 ? "Rain" : code < 80 ? "Snow" : code < 85 ? "Showers" : code < 90 ? "Snow showers" : "Thunderstorm");
    }

    function iconOf(code: int, day = true): string {
        if (code < 2)
            return day ? "sun" : "moon";
        return code === 2 ? (day ? "cloudSun" : "cloudMoon") : code === 3 ? "cloud" : code < 50 ? "fog" : code < 70 || code >= 80 && code < 85 ? "rain" : code < 90 ? "snow" : "storm";
    }

    function get(url: string, done: var): var {
        const job = new XMLHttpRequest();
        job.onreadystatechange = () => {
            if (job.readyState !== XMLHttpRequest.DONE)
                return;
            let answer = null;
            try {
                answer = job.status === 200 ? JSON.parse(job.responseText) : null;
            } catch (error) {}
            done(job, answer);
        };
        job.open("GET", url);
        job.send();
        return job;
    }

    function refresh(): void {
        if (!set)
            return;
        // Two decimals are about a kilometre, which is close enough.
        const at = `latitude=${Config.weather.latitude.toFixed(2)}&longitude=${Config.weather.longitude.toFixed(2)}`;
        request = get(`https://api.open-meteo.com/v1/forecast?${at}&current=temperature_2m,apparent_temperature,weather_code,is_day,relative_humidity_2m,wind_speed_10m&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&timezone=auto&forecast_days=5`, (job, answer) => {
            if (job !== request)
                return;
            request = null;
            const c = answer?.current, d = answer?.daily;
            failed = !c || !d;
            if (failed)
                return;
            now = { temperature: c.temperature_2m, feels: c.apparent_temperature, code: c.weather_code, day: c.is_day === 1, humidity: c.relative_humidity_2m, wind: c.wind_speed_10m };
            days = d.time.map((date, i) => ({ date: date, code: d.weather_code[i], most: d.temperature_2m_max[i], least: d.temperature_2m_min[i], rain: d.precipitation_probability_max[i] ?? 0 }));
            read = Date.now();
        });
    }

    function search(text: string): void {
        const wanted = text.trim();
        hunt = null;
        if (wanted.length < 2) {
            places = [];
            searched = "";
            return;
        }
        hunt = get(`https://geocoding-api.open-meteo.com/v1/search?name=${encodeURIComponent(wanted)}&count=5&language=en&format=json`, (job, answer) => {
            if (job !== hunt)
                return;
            hunt = null;
            places = (answer?.results ?? []).map(p => ({ name: p.name, about: [p.admin1, p.country].filter(t => t && t !== p.name).join(", "), latitude: p.latitude, longitude: p.longitude }));
            searched = answer ? wanted : "";
        });
    }

    // Where the connection is, which is the right city or one near it.
    function locate(): void {
        looked = Date.now();
        get("https://get.geojs.io/v1/ip/geo.json", (job, answer) => {
            const latitude = Number(answer?.latitude), longitude = Number(answer?.longitude);
            const name = String(answer?.city || answer?.region || "");
            // A place can have been chosen meanwhile.
            if (!finding || !name || !isFinite(latitude) || !isFinite(longitude) || name === Config.weather.place)
                return;
            take({ name: name, latitude: latitude, longitude: longitude }, true);
        });
    }

    // One picked by hand stays. Without any, none is looked for either.
    function choose(place: var): void {
        Config.weather.find = false;
        take(place, false);
    }

    function find(): void {
        Config.weather.find = true;
        Config.save();
        locate();
    }

    // The forecast for a date, if it is that near.
    function dayOf(date: date): var {
        const wanted = Qt.formatDate(date, "yyyy-MM-dd");
        return ready ? days.find(d => d.date === wanted) ?? null : null;
    }

    function take(place: var, found: bool): void {
        Config.weather.found = found;
        now = null;
        days = [];
        read = 0;
        request = null;
        Config.weather.latitude = place?.latitude ?? 0;
        Config.weather.longitude = place?.longitude ?? 0;
        Config.weather.place = place?.name ?? "";
        Config.save();
        refresh();
    }

    Timer {
        interval: 60000
        repeat: true
        running: root.finding
        triggeredOnStart: true
        // A laptop travels, so it looks again now and then. Without a network, soon.
        onTriggered: {
            if (Date.now() - root.looked > (root.set ? 6 * 3600000 : 5 * 60000) && !Idle.dark)
                root.locate();
        }
    }

    // Looks at the clock, since a timer stands still while the computer sleeps.
    Timer {
        interval: 60000
        repeat: true
        running: root.set
        triggeredOnStart: true
        onTriggered: {
            const age = Date.now() - root.read;
            if (age > 30 * 60000 && !Idle.dark && !root.request)
                root.refresh();
            if (age > 4 * 3600000)
                root.now = null; // too old to be true
        }
    }
}
