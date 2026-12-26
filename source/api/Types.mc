import Toybox.Communications;
import Toybox.Lang;

typedef Coordinate as Float or Double;
// Stops saved before version 1.2.1 have no platform
typedef SavedStop as [String?, String, String?, Coordinate, Coordinate]
    or [String?, String, String?, Coordinate, Coordinate, String?];
typedef SavedDeparture as [String, Number, Number?];
typedef SavedBoard as [Number, SavedStop, Array<SavedDeparture>];
typedef Json as Dictionary<String, Object?>;
typedef JsonList as Array<Json>;
typedef Params as Dictionary<Object, Object>;
// The SDK leaves out arrays, but they arrive too
typedef ResponseData as Communications.ContentType or Json or JsonList or Null;
typedef ResponseCallback as Method(code as Number, data as ResponseData) as Void;
typedef StopsCallback as Method(stops as Array<Stop>) as Void;
typedef DeparturesCallback as Method(departures as Array<Departure>, fromBackup as Boolean) as Void;
typedef ErrorCallback as Method(message as String) as Void;
typedef PlaceCallback as Method(place as Place) as Void;
