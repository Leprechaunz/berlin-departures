import Toybox.Application;
import Toybox.Lang;

(:glance)
module Filter {
    const KEY = "hidden";
    const CHOICES = [TRANSPORT_SUBWAY, TRANSPORT_SUBURBAN, TRANSPORT_TRAM, TRANSPORT_BUS,
        TRANSPORT_REGIONAL, TRANSPORT_EXPRESS, TRANSPORT_FERRY] as Array<Transport>;

    function excluded() as Array<Transport> {
        var saved = Application.Storage.getValue(KEY) as Array<Transport>?;
        return saved != null ? saved : [] as Array<Transport>;
    }

    function shown() as Array<Transport> {
        var off = excluded();
        var result = [] as Array<Transport>;
        for (var i = 0; i < CHOICES.size(); i++) {
            if (off.indexOf(CHOICES[i]) < 0) {
                result.add(CHOICES[i]);
            }
        }
        return result;
    }

    function isActive() as Boolean {
        return excluded().size() > 0;
    }

    // False if nothing would be left: BVG answers that with an error
    function toggle(transport as Transport) as Boolean {
        var off = excluded();
        if (off.indexOf(transport) >= 0) {
            off.remove(transport);
        } else if (off.size() + 1 < CHOICES.size()) {
            off.add(transport);
        } else {
            return false;
        }
        Application.Storage.setValue(KEY, off as Application.Storage.ValueType);
        return true;
    }
}
