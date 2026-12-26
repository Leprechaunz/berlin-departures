import Toybox.Communications;
import Toybox.Lang;

// Both sources return stops as a top-level JSON array, which a watch may reject.
// The second request of each source returns an object instead.
class StopsLoader {
    // An unreadable answer that took longer than this is an outage
    private const OUTAGE_MS = 7000;

    private var client as HttpClient;
    private var lat as Float or Double = 0.0;
    private var lon as Float or Double = 0.0;
    private var walkMinutes as Number = 5;
    // Cleared after use: a reference cycle with the screen would leak memory
    private var onDone = null;
    private var onError = null;

    function initialize(client as HttpClient) {
        self.client = client;
    }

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

    function cancel() as Void {
        forget();
        client.cancelAll();
    }

    function forget() as Void {
        onDone = null;
        onError = null;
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
        Transitous.deactivate();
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
