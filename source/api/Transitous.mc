import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;

// Usage policy: open source, non-commercial, User-Agent with contact details,
// visible link to https://transitous.org/sources/
(:glance)
module Transitous {
    const BASE_URL = "https://api.transitous.org/api";
    const USER_AGENT = "BerlinDepartures/1.4.2 (https://github.com/Leprechaunz/berlin-departures)";
    const ACTIVE_SECONDS = 300;

    var activeUntil as Number = 0;

    function activate() as Void {
        activeUntil = Time.now().value() + ACTIVE_SECONDS;
    }

    function deactivate() as Void {
        activeUntil = 0;
    }

    function isActive() as Boolean {
        return Time.now().value() < activeUntil;
    }

    function request(client as HttpClient, path as String, params as Params, callback as ResponseCallback) as Void {
        client.get(BASE_URL + path, params, {"User-Agent" => USER_AGENT}, callback);
    }

    function requestNearby(client as HttpClient, lat as Coordinate, lon as Coordinate, callback as ResponseCallback) as Void {
        request(client, "/v1/reverse-geocode", {
            "place" => lat.format("%.4f") + "," + lon.format("%.4f"),
            "type" => "STOP"
        }, callback);
    }

    function requestAround(client as HttpClient, lat as Coordinate, lon as Coordinate, callback as ResponseCallback) as Void {
        request(client, "/v5/stoptimes", {
            "center" => lat.format("%.4f") + "," + lon.format("%.4f"),
            "radius" => "500",
            "n" => "4"
        }, callback);
    }

    function requestDepartures(client as HttpClient, stop as Stop, results as Number,
            cursor as String?, callback as ResponseCallback) as Void {
        var params = {
            "center" => stop.lat.format("%.5f") + "," + stop.lon.format("%.5f"),
            "radius" => "100",
            "exactRadius" => "true",
            "n" => results.toString()
        };
        if (cursor != null) {
            params.put("pageCursor", cursor);
        }
        if (Filter.isActive()) {
            params.put("mode", modes(Filter.shown()));
        }
        request(client, "/v5/stoptimes", params, callback);
    }

    function modes(shown as Array<Transport>) as String {
        var result = "";
        for (var i = 0; i < shown.size(); i++) {
            result += (i > 0 ? "," : "") + mode(shown[i]);
        }
        return result;
    }

    function mode(transport as Transport) as String {
        switch (transport) {
            case TRANSPORT_SUBWAY:
                return "SUBWAY";
            case TRANSPORT_SUBURBAN:
                return "SUBURBAN";
            case TRANSPORT_TRAM:
                return "TRAM";
            case TRANSPORT_BUS:
                return "BUS";
            case TRANSPORT_FERRY:
                return "FERRY";
            case TRANSPORT_REGIONAL:
                return "REGIONAL_RAIL,REGIONAL_FAST_RAIL";
            default:
                return "HIGHSPEED_RAIL,LONG_DISTANCE,NIGHT_RAIL";
        }
    }

    // "de-VBB_de:11000:900078105::1" -> "900078105", the id BVG uses.
    function bvgId(id as String?) as String? {
        if (id == null) {
            return null;
        }
        for (var i = 0; i < 2; i++) {
            var colon = id.find(":");
            if (colon == null) {
                return null;
            }
            id = Format.slice(id, colon + 1, id.length());
        }
        var end = id.find(":");
        if (end != null) {
            id = Format.slice(id, 0, end);
        }
        return id.length() == 9 && Format.slice(id, 0, 3).equals("900") ? id : null;
    }

    function distance(lat1 as Coordinate, lon1 as Coordinate,
            lat2 as Coordinate, lon2 as Coordinate) as Number {
        var dy = (lat2 - lat1) * 111195;
        var dx = (lon2 - lon1) * 111195 * Math.cos(Math.toRadians(lat1));
        return Math.sqrt(dx * dx + dy * dy).toNumber();
    }

    function parseStops(places as JsonList, lat as Coordinate, lon as Coordinate) as Array<Stop> {
        var result = [] as Array<Stop>;
        for (var i = 0; i < places.size() && result.size() < 8; i++) {
            var place = places[i];
            var name = place["name"] as String;
            var stopLat = place["lat"] as Coordinate;
            var stopLon = place["lon"] as Coordinate;
            var id = bvgId((place["stopId"] != null ? place["stopId"] : place["id"]) as String?);
            var known = false;
            for (var j = 0; j < result.size(); j++) {
                if (result[j].name.equals(name)) {
                    known = true;
                }
            }
            if (!known) {
                result.add(new Stop(id, name,
                    distance(lat, lon, stopLat, stopLon) + " " + Format.text(Rez.Strings.Meters),
                    stopLat, stopLon));
            }
        }
        return result;
    }

    function parseStopsAround(stopTimes as JsonList, lat as Coordinate, lon as Coordinate) as Array<Stop> {
        var places = [] as JsonList;
        for (var i = 0; i < stopTimes.size(); i++) {
            places.add(stopTimes[i]["place"] as Json);
        }
        return parseStops(places, lat, lon);
    }

    // The search is by coordinates, so it also finds neighbouring stops: they are
    // dropped when the chosen stop itself is in the answer.
    function parseDepartures(stopTimes as JsonList, stopId as String?) as Array<Departure> {
        var all = [] as Array<Departure>;
        var own = [] as Array<Departure>;
        for (var i = 0; i < stopTimes.size(); i++) {
            var item = stopTimes[i];
            var place = item["place"] as Json;
            var time = place["departure"] as String?;
            var cancelled = (item["cancelled"] as Boolean?) == true
                || (item["tripCancelled"] as Boolean?) == true;
            var line = (item["displayName"] != null ? item["displayName"] : item["routeShortName"]) as String?;
            if (line == null) {
                line = "?";
            }
            var number = line.find(" ("); // "RE2 (18528)" -> "RE2"
            if (number != null) {
                line = Format.slice(line, 0, number);
            }
            var departure = new Departure(
                line,
                Format.transport(Format.textOf(item, "mode")),
                Format.shortName(Format.textOf(item, "headsign")),
                cancelled || time == null ? null : Format.parseTime(time),
                Format.platform(Format.textOf(place, "track"))
            );
            all.add(departure);
            var id = bvgId(place["stopId"] as String?);
            if (id != null && id.equals(stopId)) {
                own.add(departure);
            }
        }
        return own.size() > 0 ? own : all;
    }
}
