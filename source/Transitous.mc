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

    var activeUntil as Number = 0;

    // After a BVG failure use the backup for 5 minutes, then try BVG again
    function activate() as Void {
        activeUntil = Time.now().value() + ACTIVE_SECONDS;
    }

    function deactivate() as Void {
        activeUntil = 0;
    }

    function isActive() as Boolean {
        return Time.now().value() < activeUntil;
    }

    function request(client as HttpClient, path as String, params as Dictionary, callback) as Void {
        client.get(BASE_URL + path, params, {"User-Agent" => USER_AGENT}, callback);
    }

    // Answers with a top-level array, see StopsLoader
    function requestNearby(client as HttpClient, lat, lon, callback) as Void {
        request(client, "/v1/reverse-geocode", {
            "place" => lat.format("%.4f") + "," + lon.format("%.4f"),
            "type" => "STOP"
        }, callback);
    }

    // Departures of all stops in a wide area, used to find the stops themselves
    function requestAround(client as HttpClient, lat, lon, callback) as Void {
        request(client, "/v5/stoptimes", {
            "center" => lat.format("%.4f") + "," + lon.format("%.4f"),
            "radius" => "500",
            "n" => "4"
        }, callback);
    }

    // cursor: "nextPageCursor" of the previous answer, or null
    function requestDepartures(client as HttpClient, stop as Stop, results as Number,
            cursor as String?, callback) as Void {
        var params = {
            "center" => stop.lat.format("%.5f") + "," + stop.lon.format("%.5f"),
            "radius" => "100",
            "exactRadius" => "true",
            "n" => results.toString()
        };
        if (cursor != null) {
            params.put("pageCursor", cursor);
        }
        request(client, "/v5/stoptimes", params, callback);
    }

    // "de-VBB_de:11000:900078105::1" -> "900078105", the id BVG uses.
    // Returns null for other formats.
    function bvgId(id as String?) as String? {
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
    function distance(lat1, lon1, lat2, lon2) as Number {
        var dy = (lat2 - lat1) * 111195;
        var dx = (lon2 - lon1) * 111195 * Math.cos(Math.toRadians(lat1));
        return Math.sqrt(dx * dx + dy * dy).toNumber();
    }

    // places: array of {name, lat, lon, id or stopId}. Returns every stop once.
    function parseStops(places, lat, lon) as Array<Stop> {
        var result = [] as Array<Stop>;
        for (var i = 0; i < places.size() && result.size() < 8; i++) {
            var place = places[i];
            var id = bvgId(place["stopId"] != null ? place["stopId"] : place["id"]);
            var known = false;
            for (var j = 0; j < result.size(); j++) {
                if (result[j].name.equals(place["name"])) {
                    known = true;
                }
            }
            if (!known) {
                result.add(new Stop(id, place["name"],
                    distance(lat, lon, place["lat"], place["lon"]) + " m",
                    place["lat"], place["lon"]));
            }
        }
        return result;
    }

    // Stops of a requestAround answer
    function parseStopsAround(stopTimes, lat, lon) as Array<Stop> {
        var places = [];
        for (var i = 0; i < stopTimes.size(); i++) {
            places.add(stopTimes[i]["place"]);
        }
        return parseStops(places, lat, lon);
    }

    // The search is by coordinates, so it also finds neighbouring stops: they are
    // dropped when the chosen stop itself is in the answer.
    function parseDepartures(stopTimes, stopId as String?) as Array<Departure> {
        var all = [] as Array<Departure>;
        var own = [] as Array<Departure>;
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
            var departure = new Departure(
                line,
                Format.shortName(item["headsign"] != null ? item["headsign"] : ""),
                cancelled || place["departure"] == null
                    ? null : Format.parseTime(place["departure"])
            );
            all.add(departure);
            var id = bvgId(place["stopId"]);
            if (id != null && id.equals(stopId)) {
                own.add(departure);
            }
        }
        return own.size() > 0 ? own : all;
    }
}
