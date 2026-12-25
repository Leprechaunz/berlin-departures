import Toybox.Communications;
import Toybox.Lang;
import Toybox.Time;

// Access to the public BVG API: https://v6.bvg.transport.rest
module Bvg {
    const BASE_URL = "https://v6.bvg.transport.rest";

    function request(path, params, callback) {
        params.put("pretty", "false"); // makes responses about 3x smaller
        Communications.makeWebRequest(BASE_URL + path, params, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, callback);
    }

    // Answers must be ignored once their screen is closed: showing them would
    // replace whatever screen the user went back to.
    function isObsolete(visible, code) {
        return !visible || code == Communications.REQUEST_CANCELLED;
    }

    function isTooLarge(code) {
        return code == Communications.NETWORK_RESPONSE_TOO_LARGE
            || code == Communications.NETWORK_RESPONSE_OUT_OF_MEMORY;
    }

    // True if the server is the problem, so that another server may help.
    // Codes from -1 to -199 mean the connection between watch and phone.
    function isServiceError(code) {
        return code > 0 || code <= -200;
    }

    // Returns departures as [line, direction, Unix time or null if cancelled]
    function parseDepartures(list) {
        var result = [];
        for (var i = 0; i < list.size(); i++) {
            var item = list[i];
            result.add([
                item["line"]["name"],
                shortName(item["direction"] != null ? item["direction"] : ""),
                item["when"] != null ? parseTime(item["when"]) : null
            ]);
        }
        return result;
    }

    // Returns a stop as [id, name, note, lat, lon]
    function parseStop(stop, note) {
        var location = stop["location"];
        return [stop["id"], stop["name"], note, location["latitude"], location["longitude"]];
    }

    function errorText(code) {
        if (code == Communications.BLE_CONNECTION_UNAVAILABLE) {
            return "No phone";
        }
        // An outage arrives as 5xx, or as -400 because the error page is not JSON
        if (code >= 500 || code == Communications.INVALID_HTTP_BODY_IN_NETWORK_RESPONSE) {
            return "Service is down";
        }
        return "Error " + code;
    }

    // "S+U Alexanderplatz Bhf (Berlin)" -> "S+U Alexanderplatz Bhf"
    function shortName(name) {
        var suffixes = [" (Berlin)", "(Bln)"];
        for (var i = 0; i < suffixes.size(); i++) {
            var at = name.find(suffixes[i]);
            if (at != null) {
                name = name.substring(0, at)
                    + name.substring(at + suffixes[i].length(), name.length());
            }
        }
        return name;
    }

    // "2026-12-25T17:19:00+01:00" -> Unix time in seconds
    function parseTime(s) {
        var utc = Time.Gregorian.moment({
            :year => s.substring(0, 4).toNumber(),
            :month => s.substring(5, 7).toNumber(),
            :day => s.substring(8, 10).toNumber(),
            :hour => s.substring(11, 13).toNumber(),
            :minute => s.substring(14, 16).toNumber(),
            :second => s.substring(17, 19).toNumber()
        }).value();
        if (s.length() < 25) {
            return utc; // "Z" suffix
        }
        var offset = s.substring(20, 22).toNumber() * 3600
            + s.substring(23, 25).toNumber() * 60;
        return s.substring(19, 20).equals("-") ? utc + offset : utc - offset;
    }
}
