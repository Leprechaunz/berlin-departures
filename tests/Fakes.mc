import Toybox.Lang;
import Toybox.Position;
import Toybox.Test;

(:test)
class FakeClient extends HttpClient {
    var urls as Array<String> = [] as Array<String>;
    var params as Dictionary = {};
    var elapsedMs as Number = 1000;
    var cancelled as Boolean = false;
    private var callback = null;

    function initialize() {
        HttpClient.initialize();
    }

    function get(url as String, params as Dictionary, headers as Dictionary, callback) as Void {
        urls.add(url);
        self.params = params;
        self.callback = callback;
    }

    function elapsed() as Number {
        return elapsedMs;
    }

    function cancelAll() as Void {
        cancelled = true;
    }

    function answer(code, data) as Void {
        callback.invoke(code, data);
    }

    function assertLast(count as Number, part as String) as Void {
        Test.assertEqual(urls.size(), count);
        Test.assertMessage(urls[count - 1].find(part) != null, urls[count - 1] + " has no " + part);
    }
}

(:test)
class FakeScreen {
    var stops = null;
    var departures = null;
    var fromBackup = null;
    var error = null;
    var calls as Number = 0;

    function initialize() {
        Transitous.deactivate();
    }

    function onStops(stops as Array<Stop>) as Void {
        calls++;
        self.stops = stops;
    }

    function onDepartures(departures as Array<Departure>, fromBackup as Boolean) as Void {
        calls++;
        self.departures = departures;
        self.fromBackup = fromBackup;
    }

    function onError(message as String) as Void {
        calls++;
        error = message;
    }
}

(:test)
module Fakes {
    function position(lat, lon, accuracy) as Position.Info {
        var info = new Position.Info();
        info.position = new Position.Location({:latitude => lat, :longitude => lon, :format => :degrees});
        info.accuracy = accuracy;
        return info;
    }

    function bvgStop() {
        return {"id" => "900100003", "name" => "S+U Alexanderplatz Bhf (Berlin)", "distance" => 138,
            "location" => {"latitude" => 52.5215, "longitude" => 13.4113}};
    }

    function transitousStop() {
        return {"id" => "de-VBB_de:11000:900100003::1", "name" => "S+U Alexanderplatz Bhf (Berlin)",
            "lat" => 52.5215, "lon" => 13.4113};
    }

    function bvgDepartures() {
        return {"departures" => [{"line" => {"name" => "U2"}, "direction" => "Pankow",
            "when" => "2026-12-25T17:19:00+01:00"}]};
    }

    function transitousDepartures(line, cursor) {
        return {"nextPageCursor" => cursor, "stopTimes" => [{"displayName" => line, "headsign" => "Pankow",
            "place" => {"stopId" => "de-VBB_de:11000:900100003::2", "departure" => "2026-12-25T16:19:00Z",
                "name" => "S+U Alexanderplatz Bhf (Berlin)", "lat" => 52.5215, "lon" => 13.4113}}]};
    }

    function startStops(client as FakeClient, screen as FakeScreen) as StopsLoader {
        var loader = new StopsLoader(client);
        loader.start(52.5219, 13.4132, screen.method(:onStops), screen.method(:onError));
        return loader;
    }

    function startDepartures(client as FakeClient, screen as FakeScreen, id as String?) as DeparturesLoader {
        var loader = new DeparturesLoader(client, new Stop(id, "Alexanderplatz", null, 52.5215, 13.4113));
        loader.start(screen.method(:onDepartures), screen.method(:onError));
        return loader;
    }
}
