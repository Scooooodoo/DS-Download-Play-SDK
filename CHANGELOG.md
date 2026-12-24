# v0.1.0

Initial public SDK derived from recovered Gartic Phone DS v0.8.23;
no fabricated previous Git history. Preserve the sender, compression,
driver, tests, pacing and minimal example. Extract endian/CRC helpers
and reliable transport; replace sample display text; resource-free builds
and synthetic test fixtures default. The original game continues development
separately.

## Known limitations and roadmap

- Stock Download Play needs a compatible privately obtained input and
  cannot be demonstrated by the public ROM alone.
- No new hardware/firmware boot, physical RF timing or measured power claim.
- The minimal example demonstrates delivery and boot record, not a
  complete wireless gameplay layer. Transport is provided for integration.
- Validate DS/DS Lite, DSi/3DS DS mode, seven guest hardware, late replies,
  interrupted transmissions, and multiple successive sessions.
- Extend examples, document stable interface/versioning, automate CI and
  publish reproducible hardware timing/power reports without private dumps.
