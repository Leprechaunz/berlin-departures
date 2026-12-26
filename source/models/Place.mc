import Toybox.Lang;

class Place {
    var lat as Coordinate;
    var lon as Coordinate;
    var time as Number; // Unix time of the GPS fix

    function initialize(lat as Coordinate, lon as Coordinate, time as Number) {
        self.lat = lat;
        self.lon = lon;
        self.time = time;
    }
}
