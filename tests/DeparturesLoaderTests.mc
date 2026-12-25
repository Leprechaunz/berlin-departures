import Toybox.Lang;
import Toybox.Test;

(:test)
function testDeparturesFromBvg(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    var loader = Fakes.startDepartures(client, screen, "900100003");
    client.assertLast(1, "bvg.transport.rest/stops/900100003/departures");
    loader.load(); // still busy: no second request
    Test.assertEqual(client.urls.size(), 1);
    client.answer(200, Fakes.bvgDepartures());
    Test.assertEqual(screen.departures[0].line, "U2");
    Test.assert(!screen.fromBackup);
    loader.load();
    Test.assertEqual(client.urls.size(), 2);
    return true;
}

(:test)
function testDeparturesTooLarge(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    Fakes.startDepartures(client, screen, "900100003");
    Test.assertEqual(client.params["results"], "8");
    client.answer(-402, null);
    Test.assertEqual(client.params["results"], "4");
    client.assertLast(2, "bvg.transport.rest");
    Test.assert(!Transitous.isActive());
    return true;
}

(:test)
function testDeparturesFromBackupDuringOutage(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    var loader = Fakes.startDepartures(client, screen, "900100003");
    client.answer(503, null);
    client.assertLast(2, "transitous.org/api/v5/stoptimes");
    client.answer(200, Fakes.transitousDepartures("U2", "LATER|1"));
    Test.assertEqual(screen.departures.size(), 1); // shown while the rest is loading
    Test.assertEqual(client.params["pageCursor"], "LATER|1");
    client.answer(200, Fakes.transitousDepartures("U5", "LATER|2"));
    Test.assertEqual(client.urls.size(), 3); // two parts are enough
    Test.assertEqual(screen.departures.size(), 2);
    Test.assertEqual(screen.departures[1].line, "U5");
    Test.assert(screen.fromBackup);

    // When the backup time is over, BVG is asked again
    Transitous.deactivate();
    loader.load();
    client.assertLast(4, "bvg.transport.rest");
    return true;
}

(:test)
function testDeparturesKeepFirstPart(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    Fakes.startDepartures(client, screen, "900100003");
    client.answer(503, null);
    client.answer(200, Fakes.transitousDepartures("U2", "LATER|1"));
    client.answer(503, null);
    Test.assertEqual(screen.departures.size(), 1);
    Test.assert(screen.error == null);
    Transitous.deactivate();
    return true;
}

(:test)
function testDeparturesWhenBothSourcesFail(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    Fakes.startDepartures(client, screen, "900100003");
    client.answer(503, null);
    client.answer(503, null);
    Test.assertEqual(screen.error, "Service is down");
    Test.assertEqual(client.urls.size(), 2);
    Test.assert(!Transitous.isActive());
    return true;
}

(:test)
function testDeparturesWithoutPhoneDoNotUseBackup(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    Fakes.startDepartures(client, screen, "900100003");
    client.answer(-104, null);
    Test.assertEqual(screen.error, "No phone");
    Test.assertEqual(client.urls.size(), 1);
    return true;
}

(:test)
function testDeparturesWithoutBvgId(logger as Logger) as Boolean {
    var client = new FakeClient();
    Fakes.startDepartures(client, new FakeScreen(), null);
    client.assertLast(1, "transitous.org");
    return true;
}

(:test)
function testDeparturesAfterBackAreIgnored(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    var loader = Fakes.startDepartures(client, screen, "900100003");
    loader.cancel();
    client.answer(503, null);
    Test.assertEqual(screen.calls, 0);
    Test.assertEqual(client.urls.size(), 1);
    Test.assert(!Transitous.isActive());
    return true;
}
