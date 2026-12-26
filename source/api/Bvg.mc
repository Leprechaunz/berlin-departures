import Toybox.Lang;

(:glance)
module Bvg {
    const BASE_URL = "https://v6.bvg.transport.rest";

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
            callback as ResponseCallback) as Void {
        request(client, "/stops/" + stopId + "/departures", {
            "duration" => "60",
            "results" => results.toString(),
            "remarks" => "false"
        }, callback);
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
                time != null ? Format.parseTime(time) : null
            ));
        }
        return result;
    }
}
