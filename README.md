# Nothing Ear [3] Battery for Omarchy

An Omarchy bar widget that shows the battery of your **left earbud, right earbud and
charging case** for Nothing Ear (3) and other Nothing / CMF earbuds.

![Nothing Ear battery in the Omarchy bar with the popup open](preview.png)

| Bar | Popup |
|---|---|
| ![Bar widget](screenshot-bar.png) | ![Battery popup](screenshot-popup.png) |

- Separate levels for left, right and case, with `⚡` while charging
- Turns red below a configurable threshold (default 15 %)
- Desktop notification when an earbud drops below the threshold (once per bud)
- Click opens a popup with battery bars, last update time, refresh and a shortcut to the Omarchy Bluetooth panel
- Auto-detects the connected earbuds, hides itself when they are not connected
- Read-only: it only sends the battery query, no settings are changed

## Supported devices

Tested with **Nothing Ear (3)** (B173). It uses the Nothing X battery query (`0xC007`) that
the other Nothing / CMF earbuds share, so Ear (1), Ear (2), Ear, Ear (a), CMF Buds and
similar should work too; you may need to set the RFCOMM channel (15 or 16).

## Dependencies

- Omarchy 4.5 or newer (shell plugins)
- `python3` with Bluetooth socket support (default on Arch) – no extra Python packages
- `bluetoothctl` (BlueZ, part of Omarchy)
- `notify-send` (libnotify) for the low-battery notification

## Install

```bash
omarchy plugin add https://github.com/oOSnoxXOo/omarchy-nothing-ear.git --enable
omarchy restart shell
```

Manual install: copy this folder to
`~/.config/omarchy/plugins/io.github.oosnoxxoo.nothing-ear/`, then run
`omarchy-shell shell rescanPlugins` and `omarchy plugin enable io.github.oosnoxxoo.nothing-ear`.

The widget is placed on the right side of the bar. Move it with `omarchy bar move` or by dragging.

## Usage

| Action | Result |
|---|---|
| Left click | Open / close the battery popup |
| Middle click | Refresh now |
| Right click | Notification with the current levels |

The case level is only reported while at least one earbud is in the case.

Test the helper from a terminal:

```bash
python3 ~/.config/omarchy/plugins/io.github.oosnoxxoo.nothing-ear/nothing_battery.py
```

## Settings

| Key | Default | Meaning |
|---|---|---|
| `refreshIntervalSec` | 60 | Poll interval in seconds (15–900) |
| `hideWhenDisconnected` | true | Hide the widget when the earbuds are not connected |
| `showCase` | true | Show the case level in the bar |
| `mac` | "" | Bluetooth address; empty = auto-detect by name |
| `channel` | 15 | RFCOMM channel (Ear (3) = 15, some models use 16) |
| `notifyLow` | true | Notify when an earbud drops below the threshold |
| `lowThreshold` | 15 | Low-battery threshold in percent |

## Troubleshooting

- **Only one overall percentage:** the Nothing control channel accepts one client at a time.
  Close EarA, Ear (web) or other Nothing tools, then refresh.
- **Widget missing:** `omarchy plugin list` and `journalctl --user -b | grep -i nothing-ear`.

## Remove

```bash
omarchy plugin remove io.github.oosnoxxoo.nothing-ear
omarchy restart shell
```

## Credits

Protocol details from the community projects
[nothing-ear](https://github.com/pedrordgs/nothing-ear),
[EarA](https://github.com/oneydef/eara) and
[nothing-ear-3-ctl](https://github.com/MrTomRod/nothing-ear-3-ctl).
Not affiliated with Nothing Technology. Product names are trademarks of their owners.

## License

MIT
