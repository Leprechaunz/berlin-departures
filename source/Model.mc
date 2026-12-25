import Toybox.Lang;

class Stop {
    var id as String?; // the id BVG uses, null if unknown
    var name as String;
    var note as String?; // distance or walking time, shown in lists
    var lat as Float or Double;
    var lon as Float or Double;

    function initialize(id as String?, name as String, note as String?,
            lat as Float or Double, lon as Float or Double) {
        self.id = id;
        self.name = name;
        self.note = note;
        self.lat = lat;
        self.lon = lon;
    }

    function isSame(other as Stop) as Boolean {
        return id != null ? id.equals(other.id) : name.equals(other.name);
    }

    // The watch storage only accepts simple types. The note is left out,
    // because a distance gets outdated.
    function toArray() {
        return [id, name, null, lat, lon];
    }

    static function fromArray(data) as Stop {
        return new Stop(data[0], data[1], data[2], data[3], data[4]);
    }
}

class Departure {
    var line as String;
    var direction as String;
    var time as Number?; // Unix time, null if cancelled

    function initialize(line as String, direction as String, time as Number?) {
        self.line = line;
        self.direction = direction;
        self.time = time;
    }
}
