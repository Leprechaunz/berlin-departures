# Berlin Departures

Live public transport departures around you, for the Garmin Forerunner 255 series
(255, 255 Music, 255S and 255S Music).

- Main data source: [v6.bvg.transport.rest](https://v6.bvg.transport.rest/)
- Backup for BVG outages: [Transitous](https://transitous.org/), data [sources](https://transitous.org/sources/)

## Buttons

- Stop lists: UP and DOWN move, START opens
- Departures: UP and DOWN turn pages, START reloads, holding UP saves or removes the stop
- With at least one saved stop the app starts with the favorites

## Languages

The app follows the language of the watch: English, German, Russian or Ukrainian. The texts are in
the `resources*` folders.

## Code

- `source/ui`: screens, menus and buttons
- `source/loaders`: load data and switch to the backup during an outage
- `source/api`: requests and answers of BVG and Transitous, with shared helpers
- `source/models`: the `Stop` and `Departure` classes
- `tests`: unit tests, network answers are faked in `Fakes.mc`

## Build

    SDK="$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")"
    "$SDK/bin/monkeyc" -f monkey.jungle -d fr255m -o bin/BerlinDepartures.prg -y ../developer_key.der -r -l 1

## Test

    "$SDK/bin/monkeyc" -f monkey.jungle -d fr255m -o bin/tests.prg -y ../developer_key.der -t
    open "$SDK/bin/ConnectIQ.app"
    "$SDK/bin/monkeydo" bin/tests.prg fr255m -t
