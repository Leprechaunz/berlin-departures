import Toybox.Lang;

class Departure {
    var line as String;
    var transport as String; // "bus", "tram" or anything else, in lower case
    var direction as String;
    var time as Number?; // Unix time, null if cancelled

    function initialize(line as String, transport as String, direction as String, time as Number?) {
        self.line = line;
        self.transport = transport;
        self.direction = direction;
        self.time = time;
    }
}
