import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

module MenuTitle {
    (:notFr55)
    function create(text as String) as String or Drawable {
        return text;
    }

    // The menu font of Forerunner 55 is too large for "Berlin, GPS..."
    (:fr55)
    function create(text as String) as String or Drawable {
        return new WatchUi.Text({
            :text => text,
            :font => Graphics.FONT_XTINY,
            :color => Graphics.COLOR_WHITE,
            :locX => WatchUi.LAYOUT_HALIGN_CENTER,
            :locY => WatchUi.LAYOUT_VALIGN_CENTER
        });
    }
}
