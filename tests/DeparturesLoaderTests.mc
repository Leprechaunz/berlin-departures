import Toybox.Lang;
import Toybox.Test;

(:test)
function testDeparturesFromBvg(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    var loader = Fakes.startDepartures(client, screen, "900100003");
    client.assertLast(1, "bvg.transport.rest/stops/900100003/departures");
    loader.load();
    Assert.equal(client.urls.size(), 1);
    client.answer(200, Fakes.bvgDepartures());
    Assert.equal(screen.departures[0].line, "U2");
    Test.assert(!screen.fromBackup);
    loader.load();
    Assert.equal(client.urls.size(), 2);
    return true;
}

(:test)
function testDeparturesTooLarge(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    Fakes.startDepartures(client, screen, "900100003");
    Assert.equal(client.params["results"], "8");
    client.answer(-402, null);
    Assert.equal(client.params["results"], "4");
    client.assertLast(2, "bvg.transport.rest");
    Test.assert(!Transitous.isActive());
    return true;
}

(:test)
function testDeparturesInParts(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    var loader = Fakes.startDepartures(client, screen, "900100003");
    Test.assert(!client.params.hasKey("when"));
    client.answer(200, Fakes.bvgPart(0, 8));
    Assert.equal(screen.departures.size(), 7);
    Assert.equal(client.params["when"], "1798215360"); // 17:16, the last sure departure
    client.answer(200, Fakes.bvgPart(6, 8));
    client.answer(200, Fakes.bvgPart(12, 8));
    Assert.equal(screen.departures.size(), 19);
    Assert.equal(client.urls.size(), 3);

    // A reload shows nothing until all parts are there
    screen.calls = 0;
    loader.load();
    Test.assert(!client.params.hasKey("when"));
    client.answer(200, Fakes.bvgPart(0, 8));
    Assert.equal(screen.calls, 0);
    client.answer(200, Fakes.bvgPart(6, 4));
    Assert.equal(screen.calls, 1);
    Assert.equal(screen.departures.size(), 10);
    Assert.equal(client.urls.size(), 5);
    return true;
}

(:test)
function testDeparturesKeepPartsAfterError(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    Fakes.startDepartures(client, screen, "900100003");
    client.answer(200, Fakes.bvgPart(0, 8));
    client.answer(503, null);
    Assert.equal(screen.departures.size(), 7);
    Test.assert(screen.error == null);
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
    Assert.equal(screen.departures.size(), 1);
    Assert.equal(client.params["pageCursor"], "LATER|1");
    client.answer(200, Fakes.transitousDepartures("U5", "LATER|2"));
    Assert.equal(client.urls.size(), 3);
    Assert.equal(screen.departures.size(), 2);
    Assert.equal(screen.departures[1].line, "U5");
    Test.assert(screen.fromBackup);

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
    Assert.equal(screen.departures.size(), 1);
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
    Assert.equal(screen.error, Format.text(Rez.Strings.ServiceDown));
    Assert.equal(client.urls.size(), 2);
    Test.assert(!Transitous.isActive());
    return true;
}

(:test)
function testDeparturesWithoutPhoneDoNotUseBackup(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    Fakes.startDepartures(client, screen, "900100003");
    client.answer(-104, null);
    Assert.equal(screen.error, Format.text(Rez.Strings.NoPhone));
    Assert.equal(client.urls.size(), 1);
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
    Assert.equal(screen.calls, 0);
    Assert.equal(client.urls.size(), 1);
    Test.assert(!Transitous.isActive());
    return true;
}
