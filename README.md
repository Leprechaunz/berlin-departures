# Berlin Abfahrt

Live public transport departures around you, for the Garmin Forerunner 255 Music.

- Main data source: [v6.bvg.transport.rest](https://v6.bvg.transport.rest/)
- Backup for BVG outages: [Transitous](https://transitous.org/), data [sources](https://transitous.org/sources/)

## Buttons

- Stop lists: UP and DOWN move, START opens
- Departures: UP and DOWN turn pages, START reloads, holding UP saves or removes the stop
- With at least one saved stop the app starts with the favorites

## Build

    SDK="$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")"
    "$SDK/bin/monkeyc" -f monkey.jungle -d fr255m -o bin/BerlinDepartures.prg -y ../developer_key.der -r

## Test

    "$SDK/bin/monkeyc" -f monkey.jungle -d fr255m -o bin/tests.prg -y ../developer_key.der -t
    open "$SDK/bin/ConnectIQ.app"
    "$SDK/bin/monkeydo" bin/tests.prg fr255m -t
