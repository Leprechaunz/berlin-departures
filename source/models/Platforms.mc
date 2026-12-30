import Toybox.Lang;

// A platform is nearly always one direction, so a favorite can be saved with one
(:glance)
module Platforms {
    (:typecheck(disableGlanceCheck))
    function known(departures as Array<Departure>) as Array<String> {
        var result = [] as Array<String>;
        for (var i = 0; i < departures.size(); i++) {
            var platform = departures[i].platform;
            if (platform.length() > 0 && result.indexOf(platform) < 0) {
                result = insert(result, platform);
            }
        }
        return result;
    }

    function on(platform as String, departures as Array<Departure>) as Array<Departure> {
        var result = [] as Array<Departure>;
        for (var i = 0; i < departures.size(); i++) {
            if (departures[i].platform.equals(platform)) {
                result.add(departures[i]);
            }
        }
        return result;
    }

    // The backup does not know every platform: those departures are shown when nothing else is
    function chosen(platform as String?, departures as Array<Departure>, fromBackup as Boolean) as Array<Departure> {
        if (platform == null) {
            return departures;
        }
        var result = on(platform, departures);
        return result.size() == 0 && fromBackup ? on("", departures) : result;
    }

    // "1 (U2)" -> "Track 1", the line is shown anyway. "Pos. 7" stays
    (:typecheck(disableGlanceCheck))
    function label(platform as String) as String {
        if (platform.length() == 0 || platform.find("Pos") != null) {
            return platform;
        }
        var end = platform.find(" ");
        return Format.text(Rez.Strings.Track) + " " + (end == null ? platform : Format.slice(platform, 0, end));
    }

    function insert(list as Array<String>, platform as String) as Array<String> {
        var at = 0;
        while (at < list.size() && isBefore(list[at], platform)) {
            at++;
        }
        return list.slice(0, at).add(platform).addAll(list.slice(at, null));
    }

    // Shorter names first, so that "Pos. 7" comes before "Pos. 14"
    function isBefore(a as String, b as String) as Boolean {
        if (a.length() != b.length()) {
            return a.length() < b.length();
        }
        // Forerunner 55, 245, 945 and fēnix 6 have no String.compareTo
        var charsA = a.toCharArray();
        var charsB = b.toCharArray();
        for (var i = 0; i < charsA.size(); i++) {
            if (charsA[i] != charsB[i]) {
                return charsA[i].toNumber() < charsB[i].toNumber();
            }
        }
        return false;
    }
}
