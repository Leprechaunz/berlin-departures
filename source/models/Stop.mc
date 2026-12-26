import Toybox.Lang;

(:glance)
class Stop {
    var id as String?;
    var name as String;
    var note as String?;
    var lat as Coordinate;
    var lon as Coordinate;
    var platform as String? = null; // chosen by the user, null for all

    function initialize(id as String?, name as String, note as String?,
            lat as Coordinate, lon as Coordinate) {
        self.id = id;
        self.name = name;
        self.note = note;
        self.lat = lat;
        self.lon = lon;
    }

    function isSame(other as Stop) as Boolean {
        return id != null ? id.equals(other.id) : name.equals(other.name);
    }

    function isSamePlatform(other as Stop) as Boolean {
        var mine = platform;
        return mine != null ? mine.equals(other.platform) : other.platform == null;
    }

    // The note tells the user which direction it is
    function at(platform as String?, note as String?) as Stop {
        var result = new Stop(id, name, note, lat, lon);
        result.platform = platform;
        return result;
    }

    // Without a platform the note is a distance, which is soon wrong
    function toArray() as SavedStop {
        return [id, name, platform != null ? note : null, lat, lon, platform];
    }

    static function fromArray(data as SavedStop) as Stop {
        var stop = new Stop(data[0], data[1], data[2], data[3], data[4]);
        if (data.size() > 5) {
            stop.platform = (data as Array)[5] as String?;
        }
        return stop;
    }
}
