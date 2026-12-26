import Toybox.Lang;
import Toybox.WatchUi;

module Toast {
    function show(text as ResourceId) as Void {
        if (WatchUi has :showToast) {
            WatchUi.showToast(Format.text(text), null);
        }
    }
}
