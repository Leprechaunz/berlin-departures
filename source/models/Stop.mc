import Toybox.Lang;

(:glance)
class Stop {
    var id as String?;
    var name as String;
    var note as String?;
    var lat as Coordinate;
    var lon as Coordinate;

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

    function toArray() as SavedStop {
        return [id, name, null, lat, lon];
    }

    static function fromArray(data as SavedStop) as Stop {
        return new Stop(data[0], data[1], data[2], data[3], data[4]);
    }
}
