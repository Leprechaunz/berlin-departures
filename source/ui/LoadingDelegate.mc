import Toybox.Lang;
import Toybox.WatchUi;

class LoadingDelegate extends WatchUi.BehaviorDelegate {
    private var onCancel as Method() as Void;

    function initialize(onCancel as Method() as Void) {
        BehaviorDelegate.initialize();
        self.onCancel = onCancel;
    }

    function onBack() as Boolean {
        onCancel.invoke();
        return false;
    }
}
