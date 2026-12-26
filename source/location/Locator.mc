import Toybox.Lang;
import Toybox.Position;
import Toybox.Time;

// Searches for GPS in the background and stops after a good fix, to save the battery
(:glance)
class Locator {
    private const MAX_AGE = 300;

    private var place as Place? = null;
    private var searching as Boolean = false;
    private var needsFix as Boolean = true; // then a poor fix is better than none
    private var listener as PlaceCallback? = null;

    function start() as Void {
        needsFix = true;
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

    function listen(listener as PlaceCallback) as Void {
        self.listener = listener;
        var known = place;
        if (known == null || isOld(known)) {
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
            || (accuracy == Position.QUALITY_POOR && !needsFix)) {
            return;
        }
        var found = toPlace(info);
        if (found == null) {
            return;
        }
        place = found;
        needsFix = false;
        if (accuracy > Position.QUALITY_POOR) {
            stop();
        }
        var callback = listener;
        if (callback != null) {
            callback.invoke(found);
        }
    }

    private function toPlace(info as Position.Info) as Place? {
        var position = info.position;
        var when = info.when;
        if (position == null) {
            return null;
        }
        // The watch reports 180/180 when it has no position at all
        var degrees = position.toDegrees();
        if (degrees[0] > 90 || degrees[0] < -90 || degrees[1] >= 180) {
            return null;
        }
        return new Place(degrees[0] as Coordinate, degrees[1] as Coordinate,
            when != null ? when.value() : Time.now().value());
    }
}
