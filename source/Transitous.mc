import Toybox.Communications;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;

// Backup data source, used while the BVG API is down: https://transitous.org/api/
// Usage policy: open source, non-commercial, User-Agent with contact details,
// visible link to https://transitous.org/sources/
module Transitous {
    const BASE_URL = "https://api.transitous.org/api";
    // TODO before publishing: add a contact (website or e-mail), the policy requires it
    const USER_AGENT = "BerlinAbfahrt/0.1.0";
    const ACTIVE_SECONDS = 300;

    var _activeUntil = 0;

    // After a BVG failure use the backup for 5 minutes, then try BVG again
    function activate() {
        _activeUntil = Time.now().value() + ACTIVE_SECONDS;
    }

    function deactivate() {
        _activeUntil = 0;
    }

    function isActive() {
        return Time.now().value() < _activeUntil;
    }

    function request(path, params, callback) {
        Communications.makeWebRequest(BASE_URL + path, params, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :headers => {"User-Agent" => USER_AGENT},
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, callback);
    }

    // "de-VBB_de:11000:900078105::1" -> "900078105", the id BVG uses.
    // Returns null for other formats.
    function bvgId(id) {
        if (id == null) {
            return null;
        }
        for (var i = 0; i < 2; i++) {
            var colon = id.find(":");
            if (colon == null) {
                return null;
            }
            id = id.substring(colon + 1, id.length());
        }
        var end = id.find(":");
        if (end != null) {
            id = id.substring(0, end);
        }
        return id.length() == 9 && id.substring(0, 3).equals("900") ? id : null;
    }

    // Distance in meters, precise enough for a few kilometers
    function distance(lat1, lon1, lat2, lon2) {
        var dy = (lat2 - lat1) * 111195;
        var dx = (lon2 - lon1) * 111195 * Math.cos(Math.toRadians(lat1));
        return Math.sqrt(dx * dx + dy * dy).toNumber();
    }

    // places: array of {name, lat, lon, id or stopId}.
    // Returns unique stops as [id, name, distance text, lat, lon].
    function parseStops(places, lat, lon) {
        var result = [];
        for (var i = 0; i < places.size() && result.size() < 8; i++) {
            var place = places[i];
            var id = bvgId(place["stopId"] != null ? place["stopId"] : place["id"]);
            var known = false;
            for (var j = 0; j < result.size(); j++) {
                if (result[j][1].equals(place["name"])) {
                    known = true;
                }
            }
            if (!known) {
                result.add([id, place["name"],
                    distance(lat, lon, place["lat"], place["lon"]) + " m",
                    place["lat"], place["lon"]]);
            }
        }
        return result;
    }

    // Returns departures as [line, direction, Unix time or null if cancelled].
    // The search is by coordinates, so it also finds neighbouring stops: they are
    // dropped when the chosen stop itself is in the answer.
    function parseDepartures(stopTimes, stopId) {
        var all = [];
        var own = [];
        for (var i = 0; i < stopTimes.size(); i++) {
            var item = stopTimes[i];
            var place = item["place"];
            var cancelled = item["cancelled"] == true || item["tripCancelled"] == true;
            var line = item["displayName"] != null ? item["displayName"] : item["routeShortName"];
            if (line == null) {
                line = "?";
            }
            var number = line.find(" ("); // "RE2 (18528)" -> "RE2"
            if (number != null) {
                line = line.substring(0, number);
            }
            var departure = [
                line,
                Bvg.shortName(item["headsign"] != null ? item["headsign"] : ""),
                cancelled || place["departure"] == null
                    ? null : Bvg.parseTime(place["departure"])
            ];
            all.add(departure);
            var id = bvgId(place["stopId"]);
            if (id != null && id.equals(stopId)) {
                own.add(departure);
            }
        }
        return own.size() > 0 ? own : all;
    }
}
