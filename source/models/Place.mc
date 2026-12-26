import Toybox.Lang;

(:glance)
class Place {
    var lat as Coordinate;
    var lon as Coordinate;
    var time as Number; // Unix time of the GPS fix, 0 for the default place

    function initialize(lat as Coordinate, lon as Coordinate, time as Number) {
        self.lat = lat;
        self.lon = lon;
        self.time = time;
    }

    static function berlin() as Place {
        return new Place(52.5219, 13.4132, 0);
    }
}
