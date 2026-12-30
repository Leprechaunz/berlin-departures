import Toybox.Lang;

(:glance)
module Bvg {
    const BASE_URL = "https://v6.bvg.transport.rest";
    const PRODUCT_COUNT = 7;

    function request(client as HttpClient, path as String, params as Params, callback as ResponseCallback) as Void {
        params.put("pretty", "false");
        client.get(BASE_URL + path, params, {}, callback);
    }

    function requestNearby(client as HttpClient, lat as Coordinate, lon as Coordinate, results as Number,
            callback as ResponseCallback) as Void {
        request(client, "/locations/nearby", {
            "latitude" => lat.format("%.4f"),
            "longitude" => lon.format("%.4f"),
            "results" => results.toString(),
            "poi" => "false",
            "linesOfStops" => "false"
        }, callback);
    }

    function requestReachable(client as HttpClient, lat as Coordinate, lon as Coordinate, minutes as Number,
            callback as ResponseCallback) as Void {
        request(client, "/stops/reachable-from", {
            "latitude" => lat.format("%.4f"),
            "longitude" => lon.format("%.4f"),
            "address" => "here",
            "maxDuration" => minutes.toString(),
            "maxTransfers" => "0"
        }, callback);
    }

    function requestDepartures(client as HttpClient, stopId as String, results as Number,
            from as Number?, skipped as Array<String>, callback as ResponseCallback) as Void {
        var params = {
            "duration" => "60",
            "results" => results.toString(),
            "remarks" => "false"
        };
        if (from != null) {
            params.put("when", from.toString());
        }
        for (var i = 0; i < skipped.size(); i++) {
            params.put(skipped[i], "false");
        }
        request(client, "/stops/" + stopId + "/departures", params, callback);
    }

    function skippedProducts(platform as String?, excluded as Array<Transport>) as Array<String> {
        var result = platform != null ? otherProducts(platform) : [] as Array<String>;
        for (var i = 0; i < excluded.size(); i++) {
            var names = products(excluded[i]);
            for (var j = 0; j < names.size(); j++) {
                if (result.indexOf(names[j]) < 0) {
                    result.add(names[j]);
                }
            }
        }
        return result;
    }

    function products(transport as Transport) as Array<String> {
        switch (transport) {
            case TRANSPORT_SUBWAY:
                return ["subway"];
            case TRANSPORT_SUBURBAN:
                return ["suburban"];
            case TRANSPORT_TRAM:
                return ["tram"];
            case TRANSPORT_BUS:
                return ["bus"];
            case TRANSPORT_FERRY:
                return ["ferry"];
            case TRANSPORT_REGIONAL:
                return ["regional"];
            case TRANSPORT_EXPRESS:
                return ["express"];
            default:
                return [] as Array<String>;
        }
    }

    // What never stops at a platform. "Pos. 7" is on the street, "1 (U2)" is an underground line
    function otherProducts(platform as String) as Array<String> {
        if (platform.find("Pos") != null) {
            return ["suburban", "subway", "regional", "express"];
        }
        if (platform.find("(U") != null) {
            return ["suburban", "bus", "tram", "ferry", "regional", "express"];
        }
        return [] as Array<String>;
    }

    function parseNearby(list as JsonList) as Array<Stop> {
        var result = [] as Array<Stop>;
        for (var i = 0; i < list.size(); i++) {
            result.add(parseStop(list[i], list[i]["distance"] + " " + Format.text(Rez.Strings.Meters)));
        }
        return result;
    }

    function parseReachable(groups as JsonList) as Array<Stop> {
        var result = [] as Array<Stop>;
        for (var i = 0; i < groups.size(); i++) {
            var stops = groups[i]["stations"] as JsonList;
            for (var j = 0; j < stops.size() && result.size() < 8; j++) {
                result.add(parseStop(stops[j], groups[i]["duration"] + " " + Format.text(Rez.Strings.Minutes)));
            }
        }
        return result;
    }

    function parseStop(data as Json, note as String) as Stop {
        var location = data["location"] as Json;
        return new Stop(data["id"] as String, data["name"] as String, note,
            location["latitude"] as Coordinate, location["longitude"] as Coordinate);
    }

    function parseDepartures(list as JsonList) as Array<Departure> {
        var result = [] as Array<Departure>;
        for (var i = 0; i < list.size(); i++) {
            var item = list[i];
            var line = item["line"] as Json;
            var time = item["when"] as String?;
            result.add(new Departure(
                line["name"] as String,
                Format.transport(Format.textOf(line, "product")),
                Format.shortName(Format.textOf(item, "direction")),
                time != null ? Format.parseTime(time) : null,
                Format.platform(Format.textOf(item, "platform"))
            ));
        }
        return result;
    }

    function timeOf(item as Json) as Number? {
        var time = (item["when"] != null ? item["when"] : item["plannedWhen"]) as String?;
        return time != null ? Format.parseTime(time) : null;
    }

    // At big stations BVG adds a few later departures and leaves out others before them.
    // The list has no gaps up to this time. Null if nothing is left out
    function completeUntil(list as JsonList, results as Number) as Number? {
        return list.size() < results ? null : timeOf(list[results > 1 ? results - 2 : 0]);
    }

    // Parts overlap by a minute, "seen" has the trips of the parts before
    function newDepartures(list as JsonList, until as Number?, seen as Array<String>) as JsonList {
        var result = [] as JsonList;
        for (var i = 0; i < list.size(); i++) {
            var trip = Format.textOf(list[i], "tripId");
            var time = timeOf(list[i]);
            var isSure = until == null || time == null || time <= until;
            if (isSure && (trip.length() == 0 || seen.indexOf(trip) < 0)) {
                seen.add(trip);
                result.add(list[i]);
            }
        }
        return result;
    }
}
