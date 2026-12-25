import Toybox.Communications;
import Toybox.Lang;

// Finds the stops around a position: asks BVG first, then Transitous.
//
// Both answer with a top-level JSON array. Garmin only promises support for
// top-level objects, so a watch may call such an answer unreadable. For that
// case each source has a second request, which returns an object.
class StopsLoader {
    // An unreadable answer that took longer than this is an outage
    private const OUTAGE_MS = 7000;

    private var client as HttpClient;
    private var lat as Float or Double = 0.0;
    private var lon as Float or Double = 0.0;
    private var walkMinutes as Number = 5;
    // Set only while loading. The callbacks point to the screen, which points
    // back to this loader: clearing them lets the watch free the memory.
    private var onDone = null;
    private var onError = null;

    function initialize(client as HttpClient) {
        self.client = client;
    }

    // Calls either onDone(stops) or onError(message) once
    function start(lat as Float or Double, lon as Float or Double,
            onDone as Method(stops as Array<Stop>) as Void,
            onError as Method(message as String) as Void) as Void {
        self.lat = lat;
        self.lon = lon;
        self.onDone = onDone;
        self.onError = onError;
        walkMinutes = 5;
        if (Transitous.isActive()) {
            Transitous.requestNearby(client, lat, lon, method(:onBackupNearby));
        } else {
            Bvg.requestNearby(client, lat, lon, method(:onNearby));
        }
    }

    // Later answers are ignored: showing them would replace whatever screen
    // the user went back to.
    function cancel() as Void {
        onDone = null;
        onError = null;
        client.cancelAll();
    }

    function onNearby(code, data) {
        if (isObsolete(code)) {
            return;
        }
        if (code == 200 && data instanceof Lang.Array) {
            finish(Bvg.parseNearby(data));
        } else if (code == 200 || Http.isTooLarge(code)
            || (Http.isUnreadable(code) && client.elapsed() < OUTAGE_MS)) {
            Bvg.requestReachable(client, lat, lon, walkMinutes, method(:onReachable));
        } else {
            useBackup(code);
        }
    }

    function onReachable(code, data) {
        if (isObsolete(code)) {
            return;
        }
        if (code == 200 && data instanceof Lang.Dictionary && data["reachable"] != null) {
            finish(Bvg.parseReachable(data["reachable"]));
        } else if (code == 502 && walkMinutes == 5) {
            // BVG answers 502 when nothing is reachable in that time
            walkMinutes = 10;
            Bvg.requestReachable(client, lat, lon, walkMinutes, method(:onReachable));
        } else {
            useBackup(code);
        }
    }

    function onBackupNearby(code, data) {
        if (isObsolete(code)) {
            return;
        }
        if (code == 200 && data instanceof Lang.Array) {
            finish(Transitous.parseStops(data, lat, lon));
        } else if (code == 200 || Http.isUnreadable(code)) {
            Transitous.requestAround(client, lat, lon, method(:onBackupAround));
        } else {
            failBackup(code);
        }
    }

    function onBackupAround(code, data) {
        if (isObsolete(code)) {
            return;
        }
        if (code == 200 && data instanceof Lang.Dictionary && data["stopTimes"] != null) {
            finish(Transitous.parseStopsAround(data["stopTimes"], lat, lon));
        } else {
            failBackup(code);
        }
    }

    private function isObsolete(code) as Boolean {
        return onDone == null || code == Communications.REQUEST_CANCELLED;
    }

    private function useBackup(code) as Void {
        if (Http.isServiceError(code)) {
            Transitous.activate();
            Transitous.requestNearby(client, lat, lon, method(:onBackupNearby));
        } else {
            fail(code);
        }
    }

    private function failBackup(code) as Void {
        Transitous.deactivate(); // the next attempt starts with BVG again
        fail(code);
    }

    private function finish(stops as Array<Stop>) as Void {
        var callback = onDone;
        onDone = null;
        onError = null;
        callback.invoke(stops);
    }

    private function fail(code) as Void {
        var callback = onError;
        onDone = null;
        onError = null;
        callback.invoke(Http.errorText(code));
    }
}
