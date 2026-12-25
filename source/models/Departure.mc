import Toybox.Lang;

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
