import Toybox.Lang;

// One row of the stop screen: a line, where it goes and when it leaves
class Direction {
    var line as String;
    var transport as Transport;
    var name as String;
    var platform as String;
    var times as Array<Number> = [] as Array<Number>; // sorted, empty if everything is cancelled

    function initialize(departure as Departure) {
        line = departure.line;
        transport = departure.transport;
        name = departure.direction;
        platform = departure.platform;
    }

    function matches(departure as Departure) as Boolean {
        return line.equals(departure.line) && name.equals(departure.direction);
    }

    function add(time as Number) as Void {
        var at = times.size();
        while (at > 0 && times[at - 1] > time) {
            at--;
        }
        times = times.slice(0, at).add(time).addAll(times.slice(at, null));
    }

    function isBefore(other as Direction, platform as String?) as Boolean {
        var isMine = self.platform.equals(platform);
        if (isMine != other.platform.equals(platform)) {
            return isMine;
        }
        if (times.size() == 0 || other.times.size() == 0) {
            return times.size() > other.times.size();
        }
        return times[0] < other.times[0];
    }
}

module Directions {
    // The next to leave comes first, but the saved platform is above all others
    function list(departures as Array<Departure>, platform as String?, now as Number) as Array<Direction> {
        var upcoming = Draw.upcoming(departures, now);
        var found = [] as Array<Direction>;
        for (var i = 0; i < upcoming.size(); i++) {
            var direction = find(found, upcoming[i]);
            var time = upcoming[i].time;
            if (time != null) {
                direction.add(time);
            }
        }
        var result = [] as Array<Direction>;
        for (var i = 0; i < found.size(); i++) {
            var at = result.size();
            while (at > 0 && found[i].isBefore(result[at - 1], platform)) {
                at--;
            }
            result = result.slice(0, at).add(found[i]).addAll(result.slice(at, null));
        }
        return result;
    }

    function find(list as Array<Direction>, departure as Departure) as Direction {
        for (var i = 0; i < list.size(); i++) {
            if (list[i].matches(departure)) {
                return list[i];
            }
        }
        var direction = new Direction(departure);
        list.add(direction);
        return direction;
    }
}
