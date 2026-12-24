# Public SDK verification — v0.1.0

Both ARM builds succeeded with BlocksDS 1.24.0 and Wonderful GCC 16.2.0.
`make test` passed with AddressSanitizer and UndefinedBehaviorSanitizer.
Covered package/CRC and bounds checks, compression and patchable boot record,
one-through-seven receiver reconstruction under loss, late control ACK,
broadcast cohorts, queue/race/association/receive filter regressions,
pacing and wrapping time. The added standalone reliable-object transport
test sends maximum-sized objects to seven peers and returns them to the
host under loss, duplication, corruption and backpressure. See test-results.txt.

An additional **local-only** transfer reconstruction with the recovered
private startup and the newly built example guest passed all 16 scenarios.
Only model timing and packet counts are included in transfer-model.csv.
Clean seven-peer model: 44.070 s; all-loss seven-peer model: 57.244 s;
late-receiver model: 62.680 s. These are not real RF or stock-menu boot
measurements and will vary with application and conditions.

Public ROMs embed zero private bundle bytes. Both were inspected for the
complete recovered signed startup and its signature; neither was found.
The public guest demonstrates unbound mode when run as standalone homebrew.
The public host reports a missing bundle when starting a transfer. No
new physical or emulator launch or RF test was performed. Example
binaries are compile-tested and covered by the portable protocol tests.

| Binary | Bytes | SHA-256 |
| --- | ---: | --- |
| host.nds | 135168 | 2a81b854a426ac667c3a8b7c20b691859a0a2e8810baad19371ae96b67147aa1 |
| guest.nds | 106496 | c14cf8c2f18bd2d369837832d2c9df71f1d612706fb92bd8eebd41dab0da211 |

The GNU linker emits a GNU-stack note for existing toolchain objects;
build succeeds. tools/check_public_release.py repeats the structural checks.
