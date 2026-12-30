<img src="docs/logo.png" width="96" alt="Berlin Departures logo">

# Berlin Departures

**[Install from the Garmin Connect IQ Store](https://apps.garmin.com/apps/bf817b64-61b3-4d36-8eee-39dfb285954a)**

Live public transport departures around you, for Garmin watches:

- Forerunner 55, 70, 165, 170, 245, 255, 265, 570, 745, 945, 955, 965 and 970, with their S and Music versions
- fēnix 6, 6 Pro, 7, 7 Pro, 8, 8 Pro, 9, 9 Pro and E, in all sizes
- Enduro 1, 3 and 4
- epix (Gen 2) and epix Pro
- Venu, Venu 2, 3 and 4, with their S and Plus versions
- Venu Sq, Sq 2 and X1
- vívoactive 4, 4S, 5 and 6
- Instinct 3 AMOLED
- MARQ (Gen 1, 2 and 3)
- Approach S50, S70 and S72
- Descent G2, Mk2 and Mk3
- D2 Air, Air X10, Mach 1 and Mach 2
- Legacy Hero and Legacy Saga

Data sources:

- Main data source: [v6.bvg.transport.rest](https://v6.bvg.transport.rest/)
- Backup for BVG outages: [Transitous](https://transitous.org/), data [sources](https://transitous.org/sources/), stops from [OpenStreetMap](https://www.openstreetmap.org/copyright)

This is a private, non-commercial project. It is not affiliated with BVG, VBB or Garmin.

## Buttons

- Stop lists: UP and DOWN move, START opens
- Departures: one row for each line and direction, with the next two times. UP and DOWN turn pages, START reloads
- Nearby stops start with the last known position, or with the centre of Berlin if there is none. GPS runs in the background and the list follows it
- Holding UP saves the stop, or removes it. At a stop with several platforms you choose one or all directions; the saved platform comes first in the list
- Watches without UP and DOWN: swipe to turn pages, hold a finger on the departures to save the stop
- The glance (only on watches with Connect IQ 4.0 or newer) shows the next departures from the saved platform of the first favorite, or of the nearest stop if there are no favorites. Grey times mean that the data is older than two minutes
- With at least one saved stop the app starts with the favorites
- "Transport" at the end of the lists hides kinds of transport, at all stops and in the glance

## Languages

The app follows the language of the watch: English, French, German, Russian or Ukrainian. The texts are in
the `resources*` folders.

## Privacy

- To find stops nearby, the app sends the coordinates of the watch to v6.bvg.transport.rest, and during an outage to Transitous. The requests go through the phone, so these services also see its IP address
- Saved stops stay on the watch
- The author of the app receives no data. There are no accounts, ads or analytics

## Contact

Questions and problems: [GitHub issues](https://github.com/Leprechaunz/berlin-departures/issues)

## Code

- `source/ui`: screens, menus and buttons
- `source/location`: GPS search in the background
- `source/loaders`: load data and switch to the backup during an outage
- `source/api`: requests and answers of BVG and Transitous, with shared helpers
- `source/models`: the `Stop`, `Departure` and other data classes
- `tests`: unit tests, network answers are faked in `Fakes.mc`

## Build

    SDK="$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")"
    "$SDK/bin/monkeyc" -f monkey.jungle -d fr255m -o bin/BerlinDepartures.prg -y ../developer_key.der -r -l 3

## Test

    "$SDK/bin/monkeyc" -f monkey.jungle -d fr255m -o bin/tests.prg -y ../developer_key.der -t -l 3
    open "$SDK/bin/ConnectIQ.app"
    "$SDK/bin/monkeydo" bin/tests.prg fr255m -t

## Releases

1. Raise `version` in `manifest.xml` and `USER_AGENT` in `Transitous.mc`, then push.
2. Create a GitHub release with the tag `v<version>`. GitHub Actions runs the tests and attaches the signed `.iq`.
3. Upload the `.iq` in the [Garmin developer dashboard](https://apps.garmin.com/developer/dashboard), Garmin has no API for this.

## License

[MIT](LICENSE)
