import Toybox.Communications;
import Toybox.Lang;

(:glance)
class DeparturesLoader {
    private const SEARCH_PARTS = 4;
    private var client as HttpClient;
    private var stop as Stop;
    // Answers of 15 KB were rejected in the simulator, these sizes stay near 10 KB
    private var results as Number = 8;
    private var backupResults as Number = 4;
    private var parts as Number = 3; // enough for a few departures on each platform
    private var platform as String? = null; // null for all
    private var part as Number = 0;
    private var from as Number? = null;
    private var seen as Array<String> = [] as Array<String>;
    private var collected as Array<Departure> = [] as Array<Departure>;
    private var firstPart as JsonList? = null;
    private var delivered as Boolean = false;
    private var loading as Boolean = false;
    private var onDone as DeparturesCallback? = null;
    private var onError as ErrorCallback? = null;

    function initialize(client as HttpClient, stop as Stop) {
        self.client = client;
        self.stop = stop;
    }

    function limit(results as Number, backupResults as Number) as Void {
        self.results = results;
        self.backupResults = backupResults;
        parts = 1;
    }

    // Loads on until there are enough departures on one platform
    function search(platform as String) as Void {
        self.platform = platform;
        parts = SEARCH_PARTS;
    }

    function start(onDone as DeparturesCallback, onError as ErrorCallback) as Void {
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
        part = 0;
        from = null;
        seen = [] as Array<String>;
        collected = [] as Array<Departure>;
        request();
    }

    private function request() as Void {
        var skipped = Bvg.skippedProducts(platform, Filter.excluded());
        if (skipped.size() == Bvg.PRODUCT_COUNT) {
            deliver([] as Array<Departure>, false);
            return;
        }
        loading = true;
        var id = stop.id;
        if (id == null || Transitous.isActive()) {
            firstPart = null;
            Transitous.requestDepartures(client, stop, backupResults, null, method(:onBackupDepartures));
        } else {
            Bvg.requestDepartures(client, id, results, from, skipped, method(:onDepartures));
        }
    }

    function onDepartures(code as Number, data as ResponseData) as Void {
        if (isObsolete(code)) {
            return;
        }
        loading = false;
        if (code == 200 && data instanceof Lang.Dictionary && data["departures"] != null) {
            addPart(data["departures"] as JsonList);
        } else if (part > 0) {
            if (Http.isTooLarge(code) && results > 1) {
                results = results / 2;
            }
            deliver(collected, false);
        } else if (Http.isTooLarge(code) && results > 1) {
            results = results / 2;
            load();
        } else if (Http.isServiceError(code)) {
            Transitous.activate();
            load();
        } else {
            fail(code);
        }
    }

    function onBackupDepartures(code as Number, data as ResponseData) as Void {
        if (isObsolete(code)) {
            return;
        }
        loading = false;
        var previous = firstPart;
        if (code == 200 && data instanceof Lang.Dictionary && data["stopTimes"] != null) {
            var stopTimes = data["stopTimes"] as JsonList;
            if (previous != null) {
                firstPart = null;
                previous.addAll(stopTimes);
                deliver(Transitous.parseDepartures(previous, stop.id), true);
                return;
            }
            firstPart = stopTimes;
            var cursor = data["nextPageCursor"] as String?;
            if (!delivered || cursor == null) {
                deliver(Transitous.parseDepartures(stopTimes, stop.id), true);
            }
            if (cursor != null) {
                loading = true;
                Transitous.requestDepartures(client, stop, backupResults, cursor, method(:onBackupDepartures));
            }
        } else if (previous != null) {
            deliver(Transitous.parseDepartures(previous, stop.id), true);
        } else if (Http.isTooLarge(code) && backupResults > 1) {
            backupResults = backupResults / 2;
            load();
        } else {
            Transitous.deactivate();
            fail(code);
        }
    }

    private function addPart(list as JsonList) as Void {
        var until = Bvg.completeUntil(list, results);
        collected.addAll(Bvg.parseDepartures(Bvg.newDepartures(list, until, seen)));
        part++;
        var wanted = platform;
        var found = wanted != null ? Platforms.on(wanted, collected).size() : 0;
        var isLast = until == null || part >= parts || found >= Draw.ENOUGH;
        if (isLast || (!delivered && (wanted == null || found > 0))) {
            deliver(collected, false);
        }
        if (until != null && !isLast && onDone != null) {
            var previous = from;
            from = previous != null && until <= previous ? previous + 60 : until;
            request();
        }
    }

    private function isObsolete(code as Number) as Boolean {
        return onDone == null || code == Communications.REQUEST_CANCELLED;
    }

    private function deliver(departures as Array<Departure>, fromBackup as Boolean) as Void {
        delivered = true;
        var callback = onDone;
        if (callback != null) {
            callback.invoke(departures, fromBackup);
        }
    }

    private function fail(code as Number) as Void {
        var callback = onError;
        if (callback != null) {
            callback.invoke(Http.errorText(code));
        }
    }
}
