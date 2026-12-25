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
    Test.assertEqual(Http.errorText(-104), Format.text(Rez.Strings.NoPhone));
    Test.assertEqual(Http.errorText(503), Format.text(Rez.Strings.ServiceDown));
    Test.assertEqual(Http.errorText(-400), Format.text(Rez.Strings.ServiceDown));
    Test.assertEqual(Http.errorText(-300), Format.text(Rez.Strings.Error) + " -300");
    return true;
}
