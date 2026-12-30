import Toybox.Lang;
import Toybox.Test;

(:test)
function testPageDotsStayOnScreen(logger as Logger) as Boolean {
    Assert.equal(PageDots.distance(260, 4), 15);
    Test.assert(PageDots.distance(260, 20) * 20 <= 260 * 55 / 100);
    Test.assert(PageDots.distance(208, 15) > 0);
    return true;
}
