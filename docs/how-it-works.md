# How NetBar works

Back to the [README](../README.md). Release steps and hard constraints are in
[DESIGN-NOTES.md](DESIGN-NOTES.md).

## Sampling and counting

- **Counters**: `sysctl NET_RT_IFLIST2` with 64-bit `if_data64` records (32-bit `getifaddrs`
  counters wrap in about 34 s at 1 Gbps).
- **One interface**: the primary interface from `SCDynamicStore`
  (`State:/Network/Global/IPv4`), or the one you pin in the picker; VPN traffic is never
  double-counted across `utun` and `en0`.
- **Adaptive cadence**: 2 s while traffic moves or the panel is open, then slower; see Battery.
- **Sleep aware**: sampling pauses when the displays sleep and the baseline resets on wake, so
  the first tick after wake is not hours of traffic at once.
- **Menu bar cost**: the label is fixed-width (figure-space padded, monospaced digits) and only
  reassigned when its text changes; the stacked style is a cached template `NSImage`, because
  `MenuBarExtra` flattens text labels to a single line.

## Interface picker

NetBar counts one interface, never a sum: the system's primary interface by default. When more
than one is up with an address (a VPN's `utun` next to Wi-Fi, say), the **Interface** row becomes
a menu and you can pin the one the menu bar counts. The choice persists; while a pinned interface
is down the row reads "down, using auto" and the primary interface is counted until it returns.

## What leaves your Mac

- **Public IP**: fetched from `api.ipify.org` only while the panel is open, never in the
  background, and cached for 5 minutes. **Look up public IP** in the panel switches it off.
- **Starlink check**: one TCP handshake on your local network, only when the panel opens.

## Starlink

When the panel opens, NetBar makes one TCP handshake to the dish's fixed address
(`192.168.100.1:9200`). That stays on your LAN and moves zero bytes over the satellite link. If a
dish answers, a **Starlink** row appears with a **Dishy** link to the dish's own status page and,
optionally, a **Dashboard** link to any https page you name:

```sh
defaults write com.parsa.netbar starlinkDashboardURL https://example.com
# remove it again
defaults delete com.parsa.netbar starlinkDashboardURL
```

The row is hidden on every other network. A Starlink router in bypass mode needs a static route
to `192.168.100.0/24` for the dish to be reachable at all.

## Battery

NetBar is built to be forgotten about. Sampling runs at 2 s while traffic moves or the panel is
open, backs off to 4 s after ten quiet ticks, and to 6 s when quiet under Low Power Mode (3 s
under Low Power Mode before that); every sleep has a wide tolerance so macOS can coalesce the
wakeup with others. Each tick is one `sysctl` call into a reused buffer (the size probe only
reruns when an interface appears or vanishes). Sub-megabit rates are quantized to 50 Kb steps, so
background chatter does not change the label, and an unchanged label means the cached image is
reused and the menu bar is not asked to relayout. Wi-Fi radio details are read and the public IP
looked up only while the panel is open. Sampling pauses entirely while the displays sleep.

Measured on release builds with the panel closed (CPU time over 120 s, memory from `footprint`):

| Version | Average CPU | Memory |
|---|---|---|
| 1.3 | 0.25% | 17 MB |
| 1.4 | 0.28% | 16 MB |

## Demo mode and screenshots

```sh
NETBAR_DEMO=1 build/NetBar.app/Contents/MacOS/NetBar
```

runs the app on the fixed sample values in
[`DemoFixture.swift`](../Sources/Demo/DemoFixture.swift): nothing is sampled, no Location prompt,
no public IP request. Add a path to render the panel headlessly to a 2x PNG and exit:

```sh
NETBAR_DEMO=1 NETBAR_RENDER_PANEL="$PWD/docs/panel.png" build/NetBar.app/Contents/MacOS/NetBar
NETBAR_DEMO=1 NETBAR_DEMO_PRIVACY=1 NETBAR_RENDER_PANEL="$PWD/docs/panel-privacy.png" build/NetBar.app/Contents/MacOS/NetBar
NETBAR_DEMO=1 NETBAR_RENDER_LABEL="$PWD/docs/menubar.png" build/NetBar.app/Contents/MacOS/NetBar
```

Use these for any screenshot you publish. A capture of a live session carries your real network
name and addresses. The framed pictures in `docs/readme/` are made from these three files, so
they need making again after a change to the panel.
