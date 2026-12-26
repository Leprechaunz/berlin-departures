import Toybox.Communications;
import Toybox.Lang;
import Toybox.Test;

(:test)
function testStopsFromBvg(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    Fakes.startStops(client, screen);
    client.assertLast(1, "bvg.transport.rest/locations/nearby");
    client.answer(200, [Fakes.bvgStop()]);
    Test.assertEqual(screen.calls, 1);
    Fakes.assertEqual(screen.stops[0].id, "900100003");
    Fakes.assertEqual(screen.stops[0].note, "138 " + Format.text(Rez.Strings.Meters));
    Test.assert(!Transitous.isActive());
    return true;
}

(:test)
function testStopsWhenWatchRejectsArrays(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    Fakes.startStops(client, screen);
    client.answer(-400, null); // fast, so it is not an outage
    client.assertLast(2, "bvg.transport.rest/stops/reachable-from");
    Fakes.assertEqual(client.params["maxDuration"], "5");
    client.answer(502, null);
    client.assertLast(3, "reachable-from");
    Fakes.assertEqual(client.params["maxDuration"], "10");
    client.answer(200, {"reachable" => [{"duration" => 7, "stations" => [Fakes.bvgStop()]}]});
    Fakes.assertEqual(screen.stops[0].note, "7 " + Format.text(Rez.Strings.Minutes));
    Test.assert(!Transitous.isActive());
    return true;
}

(:test)
function testStopsFromBackupDuringOutage(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    Fakes.startStops(client, screen);
    client.elapsedMs = 10000;
    client.answer(-400, null); // slow: BVG is down, do not ask it again
    client.assertLast(2, "transitous.org/api/v1/reverse-geocode");
    client.answer(200, [Fakes.transitousStop()]);
    Fakes.assertEqual(screen.stops[0].id, "900100003");
    Test.assert(Transitous.isActive());

    Fakes.startStops(client, screen);
    client.assertLast(3, "transitous.org");
    Transitous.deactivate();
    return true;
}

(:test)
function testStopsFromBackupWhenWatchRejectsArrays(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    Fakes.startStops(client, screen);
    client.answer(503, null);
    client.answer(-400, null);
    client.assertLast(3, "transitous.org/api/v5/stoptimes");
    client.answer(200, Fakes.transitousDepartures("U2", null));
    Test.assertEqual(screen.stops.size(), 1);
    Fakes.assertEqual(screen.stops[0].id, "900100003");
    Transitous.deactivate();
    return true;
}

(:test)
function testStopsWhenBothSourcesFail(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    Fakes.startStops(client, screen);
    client.answer(503, null);
    client.answer(503, null);
    Fakes.assertEqual(screen.error, Format.text(Rez.Strings.ServiceDown));
    Test.assertEqual(screen.calls, 1);
    Test.assert(!Transitous.isActive());
    return true;
}

(:test)
function testStopsWithoutPhoneDoNotUseBackup(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    Fakes.startStops(client, screen);
    client.answer(-104, null);
    Fakes.assertEqual(screen.error, Format.text(Rez.Strings.NoPhone));
    Test.assertEqual(client.urls.size(), 1);
    Test.assert(!Transitous.isActive());
    return true;
}

(:test)
function testStopsAfterBackAreIgnored(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    var loader = Fakes.startStops(client, screen);
    loader.cancel();
    Test.assert(client.cancelled);
    client.answer(200, [Fakes.bvgStop()]);
    Test.assertEqual(screen.calls, 0);

    loader.start(52.5219, 13.4132, screen.method(:onStops), screen.method(:onError));
    client.answer(Communications.REQUEST_CANCELLED, null);
    Test.assertEqual(screen.calls, 0);
    client.answer(200, [Fakes.bvgStop()]);
    Test.assertEqual(screen.calls, 1);
    return true;
}
