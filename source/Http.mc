import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;

// Meaning of response codes. Positive codes come from the server,
// negative ones from the watch or the phone.
module Http {
    function isTooLarge(code as Number) as Boolean {
        return code == Communications.NETWORK_RESPONSE_TOO_LARGE
            || code == Communications.NETWORK_RESPONSE_OUT_OF_MEMORY;
    }

    // Not JSON, or JSON that the watch does not accept
    function isUnreadable(code as Number) as Boolean {
        return code == Communications.INVALID_HTTP_BODY_IN_NETWORK_RESPONSE;
    }

    // True if the server is the problem, so that another server may help.
    // Codes from -1 to -199 mean the connection between watch and phone.
    function isServiceError(code as Number) as Boolean {
        return code > 0 || code <= -200;
    }

    function errorText(code as Number) as String {
        if (code == Communications.BLE_CONNECTION_UNAVAILABLE) {
            return "No phone";
        }
        // An outage arrives as 5xx, or as unreadable because the error page is not JSON
        if (code >= 500 || isUnreadable(code)) {
            return "Service is down";
        }
        return "Error " + code;
    }
}

// Sends requests. Tests replace it with a fake.
class HttpClient {
    private var startedAt as Number = 0;

    function initialize() {
    }

    // callback: method(code, data)
    function get(url as String, params as Dictionary, headers as Dictionary, callback) as Void {
        startedAt = System.getTimer();
        Communications.makeWebRequest(url, params, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :headers => headers,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, callback);
    }

    // Milliseconds since the last request was sent
    function elapsed() as Number {
        return System.getTimer() - startedAt;
    }

    function cancelAll() as Void {
        Communications.cancelAllRequests();
    }
}
