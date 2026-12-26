import Toybox.Lang;
import Toybox.Position;
import Toybox.Time;

// Searches for GPS in the background and stops after a good fix, to save the battery
class Locator {
    private const MAX_AGE = 300;

    private var place as Place? = null;
    private var searching as Boolean = false;
    private var listener = null;

    function start() as Void {
        if (!searching) {
            searching = true;
            Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPosition));
        }
    }

    function stop() as Void {
        if (searching) {
            searching = false;
            Position.enableLocationEvents(Position.LOCATION_DISABLE, method(:onPosition));
        }
    }

    function listen(listener as Method(place as Place) as Void) as Void {
        self.listener = listener;
        if (place == null || isOld(place)) {
            start();
        }
    }

    function unlisten() as Void {
        listener = null;
    }

    function lastPlace() as Place? {
        if (place == null) {
            place = toPlace(Position.getInfo());
        }
        return place;
    }

    function isOld(place as Place) as Boolean {
        return Time.now().value() - place.time > MAX_AGE;
    }

    function onPosition(info as Position.Info) as Void {
        var accuracy = info.accuracy;
        if (accuracy == null || accuracy < Position.QUALITY_POOR
            || (accuracy == Position.QUALITY_POOR && place != null)) {
            return;
        }
        var found = toPlace(info);
        if (found == null) {
            return;
        }
        place = found;
        if (accuracy > Position.QUALITY_POOR) {
            stop();
        }
        if (listener != null) {
            listener.invoke(found);
        }
    }

    private function toPlace(info as Position.Info) as Place? {
        if (info.position == null) {
            return null;
        }
        // The watch reports 180/180 when it has no position at all
        var degrees = info.position.toDegrees();
        if (degrees[0] > 90 || degrees[0] < -90 || degrees[1] >= 180) {
            return null;
        }
        return new Place(degrees[0], degrees[1],
            info.when != null ? info.when.value() : Time.now().value());
    }
}
