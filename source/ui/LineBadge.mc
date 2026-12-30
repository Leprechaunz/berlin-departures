import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Line signs like on bvg.de: boxes for U-Bahn and tram, capsules for S-Bahn and bus
(:glance)
module LineBadge {
    // The second colour is for screens with 64 colours: rounding turns brown into grey
    typedef Colors as [Number, Number];

    function colors(line as String, transport as Transport) as Colors {
        switch (transport) {
            case TRANSPORT_SUBWAY:
                return subwayColors(line);
            case TRANSPORT_SUBURBAN:
                return suburbanColors(line);
            case TRANSPORT_BUS:
                return [0x95276E, 0xAA0055];
            case TRANSPORT_TRAM:
            case TRANSPORT_REGIONAL:
                return [0xBE1414, 0xAA0000];
            case TRANSPORT_FERRY:
                return [0x528DBA, 0x55AAFF];
            default:
                return [0x555555, 0x555555];
        }
    }

    function subwayColors(line as String) as Colors {
        switch (line) {
            case "U1":
                return [0x7DAD4C, 0x55AA00];
            case "U2":
                return [0xDA421E, 0xFF0000];
            case "U3":
                return [0x16683D, 0x005500];
            case "U4":
                return [0xF0D722, 0xFFFF00];
            case "U5":
                return [0x7E5330, 0xAA5500];
            case "U6":
                return [0x8C6DAB, 0xAA55AA];
            case "U7":
                return [0x528DBA, 0x55AAFF];
            case "U8":
                return [0x224F86, 0x0055AA];
            case "U9":
                return [0xF3791D, 0xFF5500];
            default:
                return [0x115D91, 0x0055AA];
        }
    }

    function suburbanColors(line as String) as Colors {
        switch (line) {
            case "S1":
            case "S15":
                return [0xBC6194, 0xFF55AA];
            case "S2":
            case "S25":
            case "S26":
                return [0x457236, 0x005500];
            case "S3":
                return [0x115D91, 0x0055AA];
            case "S41":
                return [0xA0542E, 0xAA5500];
            case "S42":
                return [0xAF6223, 0xAA5500];
            case "S45":
            case "S46":
            case "S47":
                return [0xBC9144, 0xAAAA55];
            case "S5":
                return [0xEE771E, 0xFF5500];
            case "S7":
            case "S75":
                return [0x8C6DAB, 0xAA55AA];
            case "S8":
            case "S85":
                return [0x7DAD4C, 0x55AA00];
            case "S9":
                return [0x701C28, 0x550000];
            default:
                return [0x45935D, 0x00AA55];
        }
    }

    (:notFr55)
    function screenColor(color as Number) as Number {
        return color;
    }

    // Forerunner 55 has 8 colours: dark green would become black and purple red
    (:fr55)
    function screenColor(color as Number) as Number {
        switch (color) {
            case 0x005500:
            case 0x55AA00:
            case 0x00AA55:
                return 0x00FF00;
            case 0x55AAFF:
                return 0x00FFFF;
            case 0xAAAA55:
                return 0xFFFF00;
            case 0xAA0055:
                return 0xFF00FF;
            case 0x550000:
                return 0xFF0000;
            default:
                return color;
        }
    }

    function textColor(line as String, background as Number) as Number {
        switch (background) {
            case 0x00FF00:
            case 0x00FFFF:
            case 0xFFFF00:
                return Graphics.COLOR_BLACK;
            default:
                return line.equals("U4") ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE;
        }
    }

    (:oldAmoled)
    const IS_OLD_AMOLED = true;
    (:notOldAmoled)
    const IS_OLD_AMOLED = false;

    // Measured from the top of the text. Bitmap fonts are drawn one pixel lower than scalable ones
    function digitsMiddle(ascent as Number, hasBitmapFont as Boolean) as Number {
        return (ascent * 61 + 50) / 100 + (hasBitmapFont ? 1 : 0);
    }

    function isRound(transport as Transport) as Boolean {
        return transport == TRANSPORT_SUBURBAN || transport == TRANSPORT_BUS || transport == TRANSPORT_FERRY;
    }

    function width(dc as Dc, line as String, transport as Transport, font as FontDefinition) as Number {
        var padding = dc.getFontHeight(font) / (isRound(transport) ? 3 : 5);
        return dc.getTextWidthInPixels(line, font) + 2 * padding;
    }

    // Draws from x to the right, y is the middle. Returns the width
    function draw(dc as Dc, x as Number, y as Number, line as String, transport as Transport,
            font as FontDefinition) as Number {
        var badgeWidth = width(dc, line, transport, font);
        var height = dc.getFontHeight(font);
        var pair = colors(line, transport);
        // Only AMOLED screens need burn-in protection
        var isAmoled = System.getDeviceSettings().requiresBurnInProtection;
        var background = isAmoled ? pair[0] : screenColor(pair[1]);
        dc.setColor(background, Graphics.COLOR_TRANSPARENT);
        var hasBitmapFont = !isAmoled || IS_OLD_AMOLED;
        var textTop = y - height / 2;
        var top = textTop + digitsMiddle(Graphics.getFontAscent(font), hasBitmapFont) - height / 2;
        if (isRound(transport)) {
            dc.fillRoundedRectangle(x, top, badgeWidth, height, height / 2);
        } else {
            dc.fillRectangle(x, top, badgeWidth, height);
        }
        dc.setColor(textColor(line, background), Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + badgeWidth / 2, y, font, line, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        return badgeWidth;
    }
}
