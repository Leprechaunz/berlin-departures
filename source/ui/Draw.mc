import Toybox.Graphics;
import Toybox.Lang;

(:glance)
module Draw {
    function lineColor(transport as Transport) as Number {
        switch (transport) {
            case TRANSPORT_BUS:
                return 0xAA55FF;
            case TRANSPORT_TRAM:
                return Graphics.COLOR_RED;
            default:
                return Graphics.COLOR_BLUE;
        }
    }

    function minutes(leavesAt as Number, now as Number) as String {
        var minutes = (leavesAt - now) / 60;
        return minutes <= 0 ? Format.text(Rez.Strings.Now) : minutes + "'";
    }

    function upcoming(departures as Array<Departure>, now as Number) as Array<Departure> {
        var result = [] as Array<Departure>;
        for (var i = 0; i < departures.size(); i++) {
            var time = departures[i].time;
            if (time == null || time > now - 60) { // times are rounded to minutes
                result.add(departures[i]);
            }
        }
        return result;
    }

    // Without cancelled departures and, if there are later ones, without those leaving now
    function catchable(departures as Array<Departure>, now as Number) as Array<Departure> {
        var later = [] as Array<Departure>;
        var leaving = [] as Array<Departure>;
        for (var i = 0; i < departures.size(); i++) {
            var time = departures[i].time;
            if (time != null && time >= now + 60) {
                later.add(departures[i]);
            } else if (time != null && time > now - 60) {
                leaving.add(departures[i]);
            }
        }
        return later.size() > 0 ? later : leaving;
    }

    function fit(dc as Dc, text as String, font as FontDefinition, width as Number) as String {
        if (dc.getTextWidthInPixels(text, font) <= width) {
            return text;
        }
        while (text.length() > 1
            && dc.getTextWidthInPixels(text + "..", font) > width) {
            text = Format.slice(text, 0, text.length() - 1);
        }
        return text + "..";
    }
}
