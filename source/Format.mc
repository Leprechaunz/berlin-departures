import Toybox.Lang;
import Toybox.Time;

// Converts texts that both data sources use
module Format {
    // "S+U Alexanderplatz Bhf (Berlin)" -> "S+U Alexanderplatz Bhf"
    function shortName(name as String) as String {
        var suffixes = [" (Berlin)", "(Bln)"];
        for (var i = 0; i < suffixes.size(); i++) {
            var at = name.find(suffixes[i]);
            if (at != null) {
                name = name.substring(0, at)
                    + name.substring(at + suffixes[i].length(), name.length());
            }
        }
        return name;
    }

    // "2026-12-25T17:19:00+01:00" -> Unix time in seconds
    function parseTime(s as String) as Number {
        var utc = Time.Gregorian.moment({
            :year => s.substring(0, 4).toNumber(),
            :month => s.substring(5, 7).toNumber(),
            :day => s.substring(8, 10).toNumber(),
            :hour => s.substring(11, 13).toNumber(),
            :minute => s.substring(14, 16).toNumber(),
            :second => s.substring(17, 19).toNumber()
        }).value();
        if (s.length() < 25) {
            return utc; // "Z" suffix
        }
        var offset = s.substring(20, 22).toNumber() * 3600
            + s.substring(23, 25).toNumber() * 60;
        return s.substring(19, 20).equals("-") ? utc + offset : utc - offset;
    }
}
