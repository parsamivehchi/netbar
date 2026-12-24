# Contributing to NetBar

## Report a problem

[Open an issue](https://github.com/parsamivehchi/netbar/issues) with your macOS version, the
NetBar version and what you expected to see. Remove your network name and IP addresses from any
screenshot first; **Privacy mode** in the panel masks them.

## Change the code

1. Build with `./build.sh` (CommandLineTools is enough).
2. Render the panel from [demo mode](docs/how-it-works.md#demo-mode-and-screenshots) and look at it.
3. Read [the design notes](docs/DESIGN-NOTES.md): the constraints there are easy to break.
4. Keep pull requests small. Never commit a real network name, address or machine name.

The repository has no automated tests, so say in the pull request what you checked by hand.

## Licence

NetBar is under [PolyForm Noncommercial 1.0.0](LICENSE). See [COMMERCIAL.md](COMMERCIAL.md) for
commercial use.
