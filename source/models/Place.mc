import Toybox.Lang;

class Place {
    var lat as Float or Double;
    var lon as Float or Double;
    var time as Number; // Unix time of the GPS fix

    function initialize(lat as Float or Double, lon as Float or Double, time as Number) {
        self.lat = lat;
        self.lon = lon;
        self.time = time;
    }
}
