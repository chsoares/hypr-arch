pragma Singleton
import "root:/modules/common"
import Quickshell
import Quickshell.Io
import QtQuick

/**
 * Weather service.
 *
 * Open-Meteo is the primary provider (current conditions + 4-day forecast).
 * wttr.in is the fallback when geocoding or Open-Meteo fails.
 */
Singleton {
    id: root

    readonly property int fetchInterval: (Config.options?.bar?.weather?.fetchInterval || 10) * 60 * 1000
    readonly property string city: ((Config.options?.bar?.weather?.city ?? "").trim().length > 0)
        ? Config.options.bar.weather.city.trim()
        : "Brasilia"
    readonly property bool useUSCS: Config.options?.bar?.weather?.useUSCS || false

    property string provider: ""
    property string lastError: ""
    property bool loading: false
    property bool hasData: false
    property var geocoded: ({ name: "", latitude: null, longitude: null, country: "" })
    property string geocodedQuery: ""

    property var data: ({
        temp: "--",
        condition: "113",
        humidity: "--",
        windSpeed: "--",
        precipitation: "--",
        sunrise: "--",
        sunset: "--",
        city: "Loading...",
        description: "",
        feelsLike: "--",
        high: "--",
        low: "--"
    })
    property var forecast: []

    readonly property var weatherIcons: ({
        "113": { day: "clear_day", night: "clear_night" },
        "116": { day: "partly_cloudy_day", night: "partly_cloudy_night" },
        "119": "cloud",
        "122": "cloud",
        "143": "foggy",
        "176": "rainy",
        "200": "thunderstorm",
        "230": "snowing_heavy",
        "248": "foggy",
        "263": "rainy",
        "266": "rainy",
        "296": "rainy",
        "302": "weather_hail",
        "308": "weather_hail",
        "320": "cloudy_snowing",
        "323": "snowing",
        "326": "cloudy_snowing",
        "329": "snowing_heavy",
        "332": "snowing_heavy",
        "386": "thunderstorm",
        "395": "snowing"
    })

    readonly property var wmoToWttr: ({
        0: "113",
        1: "116",
        2: "116",
        3: "122",
        45: "143",
        48: "248",
        51: "263",
        53: "266",
        55: "296",
        56: "296",
        57: "296",
        61: "296",
        63: "302",
        65: "308",
        66: "302",
        67: "308",
        71: "323",
        73: "326",
        75: "329",
        77: "326",
        80: "296",
        81: "302",
        82: "308",
        85: "326",
        86: "329",
        95: "200",
        96: "200",
        99: "200"
    })

    readonly property var wmoDescriptions: ({
        0: "Clear sky",
        1: "Mainly clear",
        2: "Partly cloudy",
        3: "Overcast",
        45: "Fog",
        48: "Rime fog",
        51: "Light drizzle",
        53: "Moderate drizzle",
        55: "Dense drizzle",
        56: "Light freezing drizzle",
        57: "Dense freezing drizzle",
        61: "Slight rain",
        63: "Moderate rain",
        65: "Heavy rain",
        66: "Light freezing rain",
        67: "Heavy freezing rain",
        71: "Slight snow",
        73: "Moderate snow",
        75: "Heavy snow",
        77: "Snow grains",
        80: "Slight rain showers",
        81: "Moderate rain showers",
        82: "Violent rain showers",
        85: "Slight snow showers",
        86: "Heavy snow showers",
        95: "Thunderstorm",
        96: "Thunderstorm with hail",
        99: "Thunderstorm with heavy hail"
    })

    function toNumber(value) {
        const n = Number(value);
        return Number.isFinite(n) ? n : null;
    }

    function formatTemperature(celsius, withUnit) {
        const value = root.toNumber(celsius);
        if (value === null)
            return "--";
        const display = root.useUSCS ? value * 9 / 5 + 32 : value;
        const unit = withUnit === false ? "" : (root.useUSCS ? "F" : "C");
        return `${Math.round(display)}°${unit}`;
    }

    function formatWind(kmh) {
        const value = root.toNumber(kmh);
        if (value === null)
            return "--";
        if (root.useUSCS)
            return `${Math.round(value * 0.621371)} mph`;
        return `${Math.round(value)} km/h`;
    }

    function formatPrecipitation(mm) {
        const value = root.toNumber(mm);
        if (value === null)
            return "--";
        if (root.useUSCS)
            return `${(value / 25.4).toFixed(2)} in`;
        return `${value.toFixed(1)} mm`;
    }

    function formatHumidity(value) {
        const n = root.toNumber(value);
        return n === null ? "--" : `${Math.round(n)}%`;
    }

    function formatTimeString(timeStr) {
        if (!timeStr || timeStr === "--")
            return "--";
        // Already a formatted clock string from wttr.in ("06:15 AM").
        const match = String(timeStr).match(/(\d{1,2}):(\d{2})\s*(AM|PM)/i);
        if (match) {
            let hours = parseInt(match[1]);
            const minutes = match[2];
            const period = match[3].toUpperCase();
            if (period === "AM" && hours === 12) hours = 0;
            else if (period === "PM" && hours !== 12) hours += 12;
            const date = new Date();
            date.setHours(hours, parseInt(minutes), 0, 0);
            return Qt.locale().toString(date, Config.options?.time?.format ?? "hh:mm");
        }
        // ISO local time from Open-Meteo ("2026-12-29T05:42").
        const iso = new Date(timeStr);
        if (!isNaN(iso.getTime()))
            return Qt.locale().toString(iso, Config.options?.time?.format ?? "hh:mm");
        return String(timeStr);
    }

    function descriptionForWmo(code) {
        const n = Number(code);
        return root.wmoDescriptions[n] ?? root.wmoDescriptions[0];
    }

    function buildOpenMeteoForecast(daily) {
        if (!daily || !daily.time)
            return [];
        const days = [];
        for (let i = 0; i < daily.time.length; i++) {
            const code = root.wmoToWttr[Number(daily.weather_code?.[i])] ?? "113";
            days.push({
                date: daily.time[i],
                code: code,
                max: root.formatTemperature(daily.temperature_2m_max?.[i], false),
                min: root.formatTemperature(daily.temperature_2m_min?.[i], false),
                maxValue: root.toNumber(daily.temperature_2m_max?.[i]),
                minValue: root.toNumber(daily.temperature_2m_min?.[i])
            });
        }
        return days;
    }

    function buildWttrForecast(report) {
        if (!report || !report.weather)
            return [];
        const days = [];
        for (const day of report.weather) {
            const hourly = day.hourly || [];
            const noon = hourly.find(h => Number(h.time) === 1200) || hourly[4] || hourly[0];
            const code = String(noon?.weatherCode || report.current_condition?.[0]?.weatherCode || "113");
            days.push({
                date: day.date,
                code: code,
                max: root.formatTemperature(day.maxtempC, false),
                min: root.formatTemperature(day.mintempC, false),
                maxValue: root.toNumber(day.maxtempC),
                minValue: root.toNumber(day.mintempC)
            });
        }
        return days;
    }

    function applyOpenMeteo(geo, payload) {
        const current = payload?.current;
        const daily = payload?.daily;
        if (!current)
            return false;
        const wmo = Number(current.weather_code);
        const condition = root.wmoToWttr[wmo] ?? "113";
        const currentDate = String(current.time ?? "").slice(0, 10);
        const forecastDays = root.buildOpenMeteoForecast(daily).map(day => {
            if (currentDate && day.date === currentDate)
                return Object.assign({}, day, { code: condition });
            return day;
        });
        root.forecast = forecastDays;
        root.data = {
            temp: root.formatTemperature(current.temperature_2m),
            condition: condition,
            humidity: root.formatHumidity(current.relative_humidity_2m),
            windSpeed: root.formatWind(current.wind_speed_10m),
            precipitation: root.formatPrecipitation(current.precipitation),
            sunrise: root.formatTimeString(daily?.sunrise?.[0]),
            sunset: root.formatTimeString(daily?.sunset?.[0]),
            city: geo?.name || root.city,
            description: root.descriptionForWmo(wmo),
            feelsLike: root.formatTemperature(current.apparent_temperature),
            high: forecastDays[0]?.max ?? "--",
            low: forecastDays[0]?.min ?? "--"
        };
        root.provider = "open-meteo";
        root.hasData = true;
        root.loading = false;
        root.lastError = "";
        return true;
    }

    function applyWttr(report) {
        const current = report?.current_condition?.[0];
        if (!current)
            return false;
        const area = report?.nearest_area?.[0];
        const astronomy = report?.weather?.[0]?.astronomy?.[0];
        const condition = String(current.weatherCode || "113");
        const forecastDays = root.buildWttrForecast(report).map((day, index) => {
            if (index === 0)
                return Object.assign({}, day, { code: condition });
            return day;
        });
        root.forecast = forecastDays;
        root.data = {
            temp: root.formatTemperature(current.temp_C),
            condition: condition,
            humidity: root.formatHumidity(current.humidity),
            windSpeed: root.formatWind(current.windspeedKmph),
            precipitation: root.formatPrecipitation(current.precipMM),
            sunrise: root.formatTimeString(astronomy?.sunrise),
            sunset: root.formatTimeString(astronomy?.sunset),
            city: area?.areaName?.[0]?.value || root.city,
            description: current.weatherDesc?.[0]?.value || "",
            feelsLike: root.formatTemperature(current.FeelsLikeC),
            high: forecastDays[0]?.max ?? "--",
            low: forecastDays[0]?.min ?? "--"
        };
        root.provider = "wttr";
        root.hasData = true;
        root.loading = false;
        root.lastError = "";
        return true;
    }

    function refreshWeather() {
        if (root.loading)
            return;
        root.loading = true;
        root.lastError = "";

        if (root.geocodedQuery === root.city && root.geocoded.latitude !== null && root.geocoded.longitude !== null) {
            root.requestOpenMeteo();
            return;
        }
        root.requestGeocode();
    }

    // Kept for compatibility with existing startup calls.
    function fetchWeather() {
        root.refreshWeather();
    }

    function requestGeocode() {
        geocodeProc.command = [
            "curl", "-fsS", "--max-time", "8",
            `https://geocoding-api.open-meteo.com/v1/search?name=${encodeURIComponent(root.city)}&count=1&language=en&format=json`
        ];
        geocodeProc.running = false;
        geocodeProc.running = true;
    }

    function requestOpenMeteo() {
        const lat = root.geocoded.latitude;
        const lon = root.geocoded.longitude;
        openMeteoProc.command = [
            "curl", "-fsS", "--max-time", "10",
            `https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}`
                + "&current=temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,weather_code,wind_speed_10m,is_day"
                + "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset"
                + "&forecast_days=4&timezone=auto"
        ];
        openMeteoProc.running = false;
        openMeteoProc.running = true;
    }

    function fallbackToWttr(reason) {
        root.lastError = reason || "";
        wttrProc.command = [
            "curl", "-fsS", "--max-time", "10",
            `https://wttr.in/${encodeURIComponent(root.city)}?format=j1`
        ];
        wttrProc.running = false;
        wttrProc.running = true;
    }

    function finishWithError(message) {
        root.loading = false;
        root.lastError = message || qsTr("Weather unavailable");
    }

    Process {
        id: geocodeProc
        stdout: StdioCollector { id: geocodeStdout }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.fallbackToWttr("Geocoding failed");
                return;
            }
            try {
                const parsed = JSON.parse(geocodeStdout.text);
                const result = parsed?.results?.[0];
                if (!result || result.latitude === undefined || result.longitude === undefined) {
                    root.fallbackToWttr("Location not found");
                    return;
                }
                root.geocoded = {
                    name: result.name || root.city,
                    latitude: result.latitude,
                    longitude: result.longitude,
                    country: result.country || ""
                };
                root.geocodedQuery = root.city;
                root.requestOpenMeteo();
            } catch (e) {
                root.fallbackToWttr("Geocoding parse error");
            }
        }
    }

    Process {
        id: openMeteoProc
        stdout: StdioCollector { id: openMeteoStdout }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.fallbackToWttr("Open-Meteo failed");
                return;
            }
            try {
                const parsed = JSON.parse(openMeteoStdout.text);
                if (!root.applyOpenMeteo(root.geocoded, parsed))
                    root.fallbackToWttr("Open-Meteo empty response");
            } catch (e) {
                root.fallbackToWttr("Open-Meteo parse error");
            }
        }
    }

    Process {
        id: wttrProc
        stdout: StdioCollector { id: wttrStdout }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.finishWithError(root.lastError || "wttr.in failed");
                return;
            }
            try {
                const parsed = JSON.parse(wttrStdout.text);
                if (!root.applyWttr(parsed))
                    root.finishWithError("wttr.in empty response");
            } catch (e) {
                root.finishWithError("wttr.in parse error");
            }
        }
    }

    function getWeatherIcon(code, night) {
        const iconData = root.weatherIcons[String(code)];
        if (!iconData)
            return "cloud";
        if (typeof iconData === "string")
            return iconData;
        const isNight = (night === undefined) ? root.isNightTime() : !!night;
        return isNight ? iconData.night : iconData.day;
    }

    function isNightTime() {
        const now = new Date();
        const currentMinutes = now.getHours() * 60 + now.getMinutes();
        const sunriseMinutes = root.parseClockMinutes(root.data.sunrise);
        const sunsetMinutes = root.parseClockMinutes(root.data.sunset);
        if (sunriseMinutes === null || sunsetMinutes === null)
            return now.getHours() >= 18 || now.getHours() < 6;
        return currentMinutes < sunriseMinutes || currentMinutes >= sunsetMinutes;
    }

    function parseClockMinutes(str) {
        const match = String(str ?? "").match(/(\d{1,2}):(\d{2})\s*(AM|PM)?/i);
        if (!match)
            return null;
        let hours = parseInt(match[1]);
        const period = match[3] ? match[3].toUpperCase() : "";
        if (period === "AM" && hours === 12) hours = 0;
        else if (period === "PM" && hours !== 12) hours += 12;
        return hours * 60 + parseInt(match[2]);
    }

    function getMoonPhase() {
        const now = new Date();
        const year = now.getFullYear();
        const month = now.getMonth() + 1;
        const day = now.getDate();
        let c = Math.floor(year / 100);
        let e = 2 - c + Math.floor(c / 4);
        let jd = Math.floor(365.25 * (year + 4716)) + Math.floor(30.6001 * (month + 1)) + day + e - 1524.5;
        let daysSinceNew = (jd - 2451549.5) % 29.53;
        if (daysSinceNew < 0) daysSinceNew += 29.53;
        if (daysSinceNew < 1.84566) return { icon: "brightness_2", name: "New Moon" };
        if (daysSinceNew < 5.53699) return { icon: "brightness_3", name: "Waxing Crescent" };
        if (daysSinceNew < 9.22831) return { icon: "brightness_4", name: "First Quarter" };
        if (daysSinceNew < 12.91963) return { icon: "brightness_5", name: "Waxing Gibbous" };
        if (daysSinceNew < 16.61096) return { icon: "brightness_1", name: "Full Moon" };
        if (daysSinceNew < 20.30228) return { icon: "brightness_4", name: "Waning Gibbous" };
        if (daysSinceNew < 23.99361) return { icon: "brightness_3", name: "Last Quarter" };
        if (daysSinceNew < 27.68493) return { icon: "brightness_2", name: "Waning Crescent" };
        return { icon: "brightness_2", name: "New Moon" };
    }

    Timer {
        id: refreshTimer
        running: true
        repeat: true
        interval: root.fetchInterval
        triggeredOnStart: true
        onTriggered: root.refreshWeather()
    }
}
