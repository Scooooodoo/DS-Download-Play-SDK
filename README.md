# DS Download Play SDK

Reusable Nintendo DS homebrew Download Play packaging, sender state machines,
paired local-wireless driver and reliable object transport, extracted from
Gartic Phone DS v0.8.23 and its public v0.8.24 edition. MIT project code with
separately licensed dependencies. **v0.1.0** is the first public SDK release.

## Included

- C++17 DownloadPackage, DownloadPayload, DownloadSender, DownloadBroadcast,
  Boot record and pacing code from the game.
- Paired modified BlocksDS DSWiFi ARM7 and ARM9 no-IP source; the driver
  preserves its actual queue/association/receiver and airtime behavior.
- Python packer, station compression codec, embedding and refresh tools.
- Reliable object fragmentation and reassembly transport for custom local
  multiplayer (not tied to the game UI), with up to eight participants.
- Existing minimal console example: host selects one to seven guests;
  guest displays its own bound room information.
- Portable protocol, codec, shared transfer, queue and pacing regressions.

## Build

Install Wonderful/BlocksDS 1.24, GCC ARM and Python as described in
[BUILD.md](docs/BUILD.md). Run:

```sh
make -j4
make test
```

Outputs: `release/host.nds` and `release/guest.nds`. The guest builds as
standalone homebrew showing an unbound boot record. The public host can
display a guest count and checks for a bundle; it intentionally cannot send
a proprietary signed startup. For stock-firmware receiver testing with the
optional private input, follow [BUILD.md](docs/BUILD.md). Never redistribute
a privately bundled host. No BIOS, firmware, station ROM or private keys included.

See [Integration](docs/INTEGRATION.md), [Download Play](docs/DOWNLOAD_PLAY.md),
[Verification](docs/VERIFICATION.md), [credits](THIRD_PARTY.md),
[license](LICENSE), and [history and limits](CHANGELOG.md).
Related game: [Gartic-Phone-DS](https://github.com/Scooooodoo/Gartic-Phone-DS).

Primary target DS/DS Lite; DSi and 3DS family DS-mode compatibility is
a target, not freshly verified. Portable tests are not a substitute for RF
testing or a stock firmware boot.
