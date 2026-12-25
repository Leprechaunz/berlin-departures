import Toybox.Communications;
import Toybox.Lang;

class DeparturesLoader {
    private var client as HttpClient;
    private var stop as Stop;
    // Answers of 15 KB were rejected in the simulator, these sizes stay near 10 KB
    private var results as Number = 8;
    private var backupResults as Number = 4;
    private var firstPart = null;
    private var delivered as Boolean = false;
    private var loading as Boolean = false;
    private var onDone = null;
    private var onError = null;

    function initialize(client as HttpClient, stop as Stop) {
        self.client = client;
        self.stop = stop;
    }

    function start(onDone as Method(departures as Array<Departure>, fromBackup as Boolean) as Void,
            onError as Method(message as String) as Void) as Void {
        self.onDone = onDone;
        self.onError = onError;
        load();
    }

    function cancel() as Void {
        onDone = null;
        onError = null;
        loading = false;
        client.cancelAll();
    }

    function load() as Void {
        if (loading || onDone == null) {
            return;
        }
        loading = true;
        var id = stop.id;
        if (id == null || Transitous.isActive()) {
            firstPart = null;
            Transitous.requestDepartures(client, stop, backupResults, null, method(:onBackupDepartures));
        } else {
            Bvg.requestDepartures(client, id, results, method(:onDepartures));
        }
    }

    function onDepartures(code, data) {
        if (isObsolete(code)) {
            return;
        }
        loading = false;
        if (code == 200 && data instanceof Lang.Dictionary && data["departures"] != null) {
            deliver(Bvg.parseDepartures(data["departures"]), false);
        } else if (Http.isTooLarge(code) && results > 1) {
            results = results / 2;
            load();
        } else if (Http.isServiceError(code)) {
            Transitous.activate();
            load();
        } else {
            onError.invoke(Http.errorText(code));
        }
    }

    function onBackupDepartures(code, data) {
        if (isObsolete(code)) {
            return;
        }
        loading = false;
        if (code == 200 && data instanceof Lang.Dictionary && data["stopTimes"] != null) {
            if (firstPart != null) {
                firstPart.addAll(data["stopTimes"]);
                deliver(Transitous.parseDepartures(firstPart, stop.id), true);
                return;
            }
            firstPart = data["stopTimes"];
            var cursor = data["nextPageCursor"];
            if (!delivered || cursor == null) {
                deliver(Transitous.parseDepartures(firstPart, stop.id), true);
            }
            if (cursor != null) {
                loading = true;
                Transitous.requestDepartures(client, stop, backupResults, cursor, method(:onBackupDepartures));
            }
        } else if (firstPart != null) {
            deliver(Transitous.parseDepartures(firstPart, stop.id), true);
        } else if (Http.isTooLarge(code) && backupResults > 1) {
            backupResults = backupResults / 2;
            load();
        } else {
            Transitous.deactivate();
            onError.invoke(Http.errorText(code));
        }
    }

    private function isObsolete(code) as Boolean {
        return onDone == null || code == Communications.REQUEST_CANCELLED;
    }

    private function deliver(departures as Array<Departure>, fromBackup as Boolean) as Void {
        delivered = true;
        onDone.invoke(departures, fromBackup);
    }
}
