import Toybox.Lang;
import Toybox.System;

module Input {
    // Venu and vívoactive have no UP button, they are used by touch
    function hasUpButton() as Boolean {
        return (System.getDeviceSettings().inputButtons & System.BUTTON_INPUT_UP) != 0;
    }
}
