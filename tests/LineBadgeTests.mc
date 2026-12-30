import Toybox.Lang;
import Toybox.Test;

(:test)
function testLineColors(logger as Logger) as Boolean {
    Assert.equal(LineBadge.colors("U5", TRANSPORT_SUBWAY)[0], 0x7E5330);
    Assert.equal(LineBadge.colors("S25", TRANSPORT_SUBURBAN)[0], 0x457236);
    Assert.equal(LineBadge.colors("M41", TRANSPORT_BUS)[0], 0x95276E);
    Assert.equal(LineBadge.colors("M10", TRANSPORT_TRAM)[0], 0xBE1414);
    Assert.equal(LineBadge.colors("U99", TRANSPORT_SUBWAY)[0], 0x115D91);
    Assert.equal(LineBadge.colors("S99", TRANSPORT_SUBURBAN)[0], 0x45935D);
    Test.assert(LineBadge.isRound(TRANSPORT_SUBURBAN));
    Test.assert(!LineBadge.isRound(TRANSPORT_SUBWAY));
    return true;
}

// Each part of the second colour must exist on screens with 64 colours
(:test)
function testColorsForSimpleScreens(logger as Logger) as Boolean {
    var subway = ["U1", "U2", "U3", "U4", "U5", "U6", "U7", "U8", "U9", ""] as Array<String>;
    var suburban = ["S1", "S2", "S3", "S41", "S42", "S46", "S5", "S7", "S8", "S9", ""] as Array<String>;
    for (var i = 0; i < subway.size(); i++) {
        ColorAssert.simple(LineBadge.colors(subway[i], TRANSPORT_SUBWAY)[1]);
    }
    for (var i = 0; i < suburban.size(); i++) {
        ColorAssert.simple(LineBadge.colors(suburban[i], TRANSPORT_SUBURBAN)[1]);
    }
    for (var i = TRANSPORT_BUS as Number; i <= TRANSPORT_FERRY; i++) {
        ColorAssert.simple(LineBadge.colors("", i as Transport)[1]);
    }
    return true;
}

(:test)
module ColorAssert {
    function simple(color as Number) as Void {
        for (var shift = 0; shift < 24; shift += 8) {
            Assert.equal(((color >> shift) & 0xFF) % 0x55, 0);
        }
    }
}

(:test)
function testBadgeIsAroundTheDigits(logger as Logger) as Boolean {
    Assert.equal(LineBadge.digitsMiddle(37, false), 23);
    Assert.equal(LineBadge.digitsMiddle(37, true), 24);
    Assert.equal(LineBadge.digitsMiddle(23, true), 15);
    return true;
}
