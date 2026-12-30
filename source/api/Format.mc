import Toybox.Lang;
import Toybox.Time;
import Toybox.WatchUi;

(:glance)
module Format {
    function text(id as ResourceId) as String {
        return WatchUi.loadResource(id) as String;
    }

    function shortName(name as String) as String {
        var suffixes = [" (Berlin)", "(Bln)"];
        for (var i = 0; i < suffixes.size(); i++) {
            var at = name.find(suffixes[i]);
            if (at != null) {
                name = slice(name, 0, at)
                    + slice(name, at + suffixes[i].length(), name.length());
            }
        }
        var gap = name.find("  ");
        while (gap != null) {
            name = slice(name, 0, gap) + slice(name, gap + 1, name.length());
            gap = name.find("  ");
        }
        return name;
    }

    (:typecheck(disableGlanceCheck))
    function age(seconds as Number) as String {
        var value = seconds / 60;
        var unit = Rez.Strings.Minutes;
        if (value >= 48 * 60) {
            value = value / (24 * 60);
            unit = Rez.Strings.Days;
        } else if (value >= 60) {
            value = value / 60;
            unit = Rez.Strings.Hours;
        }
        return Lang.format(text(Rez.Strings.PositionAge), [value + " " + text(unit)]);
    }

    // BVG says "bus", Transitous says "BUS"
    function transport(name as String) as Transport {
        switch (name.toLower()) {
            case "bus":
                return TRANSPORT_BUS;
            case "tram":
                return TRANSPORT_TRAM;
            case "subway":
                return TRANSPORT_SUBWAY;
            case "suburban":
                return TRANSPORT_SUBURBAN;
            case "regional":
            case "regional_rail":
            case "regional_fast_rail":
                return TRANSPORT_REGIONAL;
            case "express":
            case "highspeed_rail":
            case "long_distance":
            case "night_rail":
                return TRANSPORT_EXPRESS;
            case "ferry":
                return TRANSPORT_FERRY;
            default:
                return TRANSPORT_OTHER;
        }
    }

    // The text under this key, or "" if there is none
    // Without the sections of a long platform: "7 D - G" -> "7", but "1 (U2)" stays
    function platform(name as String) as String {
        var space = name.find(" ");
        if (space == null || space == 0 || name.find("(") != null || name.find("Pos") != null) {
            return name;
        }
        return slice(name, 0, space);
    }

    function textOf(data as Json, key as String) as String {
        var value = data[key] as String?;
        return value != null ? value : "";
    }

    // "2026-12-25T17:19:00+01:00" -> Unix time in seconds
    function parseTime(s as String) as Number {
        var utc = Time.Gregorian.moment({
            :year => digits(s, 0, 4),
            :month => digits(s, 5, 7),
            :day => digits(s, 8, 10),
            :hour => digits(s, 11, 13),
            :minute => digits(s, 14, 16),
            :second => digits(s, 17, 19)
        }).value();
        if (s.length() < 25) {
            return utc;
        }
        var offset = digits(s, 20, 22) * 3600 + digits(s, 23, 25) * 60;
        return slice(s, 19, 20).equals("-") ? utc + offset : utc - offset;
    }

    function digits(s as String, start as Number, end as Number) as Number {
        return slice(s, start, end).toNumber() as Number;
    }

    function slice(s as String, start as Number, end as Number) as String {
        return s.substring(start, end) as String;
    }
}
