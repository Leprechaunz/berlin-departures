import Toybox.Lang;

(:glance)
class Departure {
    var line as String;
    var transport as Transport;
    var direction as String;
    var time as Number?; // Unix time, null if cancelled
    var platform as String; // empty if unknown

    function initialize(line as String, transport as Transport, direction as String, time as Number?,
            platform as String) {
        self.line = line;
        self.transport = transport;
        self.direction = direction;
        self.time = time;
        self.platform = platform;
    }
}
