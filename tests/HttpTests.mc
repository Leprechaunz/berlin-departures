import Toybox.Lang;
import Toybox.Test;

(:test)
function testBackupIsUsedOnlyForServiceErrors(logger as Logger) as Boolean {
    Test.assert(Http.isServiceError(503));
    Test.assert(Http.isServiceError(404));
    Test.assert(Http.isServiceError(-400));
    Test.assert(Http.isServiceError(-300));
    Test.assert(!Http.isServiceError(-104)); // no phone
    Test.assert(!Http.isServiceError(-2));   // phone does not answer
    return true;
}

(:test)
function testErrorTexts(logger as Logger) as Boolean {
    Test.assertEqual(Http.errorText(-104), "No phone");
    Test.assertEqual(Http.errorText(503), "Service is down");
    Test.assertEqual(Http.errorText(-400), "Service is down");
    Test.assertEqual(Http.errorText(-300), "Error -300");
    return true;
}
