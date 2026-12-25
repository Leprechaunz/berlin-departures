import Toybox.Lang;

// Main data source, the public BVG API: https://v6.bvg.transport.rest
module Bvg {
    const BASE_URL = "https://v6.bvg.transport.rest";

    function request(client as HttpClient, path as String, params as Dictionary, callback) as Void {
        params.put("pretty", "false"); // makes responses about 3x smaller
        client.get(BASE_URL + path, params, {}, callback);
    }

    // Answers with a top-level array, see StopsLoader
    function requestNearby(client as HttpClient, lat, lon, callback) as Void {
        request(client, "/locations/nearby", {
            "latitude" => lat.format("%.4f"),
            "longitude" => lon.format("%.4f"),
            "results" => "8",
            "poi" => "false",
            "linesOfStops" => "false"
        }, callback);
    }

    function requestReachable(client as HttpClient, lat, lon, minutes as Number, callback) as Void {
        request(client, "/stops/reachable-from", {
            "latitude" => lat.format("%.4f"),
            "longitude" => lon.format("%.4f"),
            "address" => "here",
            "maxDuration" => minutes.toString(),
            "maxTransfers" => "0"
        }, callback);
    }

    function requestDepartures(client as HttpClient, stopId as String, results as Number, callback) as Void {
        request(client, "/stops/" + stopId + "/departures", {
            "duration" => "60",
            "results" => results.toString(),
            "remarks" => "false"
        }, callback);
    }

    function parseNearby(list) as Array<Stop> {
        var result = [] as Array<Stop>;
        for (var i = 0; i < list.size(); i++) {
            result.add(parseStop(list[i], list[i]["distance"] + " m"));
        }
        return result;
    }

    // groups: stops grouped by walking time
    function parseReachable(groups) as Array<Stop> {
        var result = [] as Array<Stop>;
        for (var i = 0; i < groups.size(); i++) {
            var stops = groups[i]["stations"];
            for (var j = 0; j < stops.size() && result.size() < 8; j++) {
                result.add(parseStop(stops[j], groups[i]["duration"] + " min"));
            }
        }
        return result;
    }

    function parseStop(data, note as String) as Stop {
        var location = data["location"];
        return new Stop(data["id"], data["name"], note, location["latitude"], location["longitude"]);
    }

    function parseDepartures(list) as Array<Departure> {
        var result = [] as Array<Departure>;
        for (var i = 0; i < list.size(); i++) {
            var item = list[i];
            result.add(new Departure(
                item["line"]["name"],
                Format.shortName(item["direction"] != null ? item["direction"] : ""),
                item["when"] != null ? Format.parseTime(item["when"]) : null
            ));
        }
        return result;
    }
}
