import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;

(:glance)
module Http {
    function isTooLarge(code as Number) as Boolean {
        return code == Communications.NETWORK_RESPONSE_TOO_LARGE
            || code == Communications.NETWORK_RESPONSE_OUT_OF_MEMORY;
    }

    function isUnreadable(code as Number) as Boolean {
        return code == Communications.INVALID_HTTP_BODY_IN_NETWORK_RESPONSE;
    }

    // Codes from -1 to -199 mean the connection between watch and phone.
    function isServiceError(code as Number) as Boolean {
        return code > 0 || code <= -200;
    }

    function errorText(code as Number) as String {
        if (code == Communications.BLE_CONNECTION_UNAVAILABLE) {
            return Format.text(Rez.Strings.NoPhone);
        }
        // An outage arrives as 5xx, or as unreadable because the error page is not JSON
        if (code >= 500 || isUnreadable(code)) {
            return Format.text(Rez.Strings.ServiceDown);
        }
        return Format.text(Rez.Strings.Error) + " " + code;
    }
}

(:glance)
class HttpClient {
    private var startedAt as Number = 0;

    function initialize() {
    }

    function get(url as String, params as Params, headers as Dictionary,
            callback as ResponseCallback) as Void {
        startedAt = System.getTimer();
        Communications.makeWebRequest(url, params, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :headers => headers,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, callback as Method(code as Number, data as Communications.ContentType?) as Void);
    }

    function elapsed() as Number {
        return System.getTimer() - startedAt;
    }

    function cancelAll() as Void {
        Communications.cancelAllRequests();
    }
}
