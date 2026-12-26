import Toybox.Lang;
import Toybox.Test;

(:test)
module Assert {
    // Test.assertEqual does not accept values that may be null
    function equal(actual as Object?, expected as Object) as Void {
        Test.assertMessage(actual != null, "null instead of " + expected);
        Test.assertEqual(actual as Object, expected);
    }
}
