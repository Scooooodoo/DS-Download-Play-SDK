# Integrating a custom homebrew application

Start with examples/minimal/host.cpp and guest.cpp; the example is the
previous Developer Kit example ported to a standalone build. It links the
original game networking library rather than a new protocol.

1. Install the pinned toolchain. Build the default example. Run the guest
   as standalone homebrew to see the unbound state; the host menu reports
   a missing resource on start. Do not add proprietary files to the repo.
2. For your own application, replace guest.cpp's UI/main with your own code;
   preserve the unique 32-byte guest boot marker used by DownloadPayload.
   Build host and guest using the same code and toolchain.
3. With a compatible private package, call DownloadPayload::load and bind
   before advertising; use the sender's callbacks and mask, not a loop
   sending independent full downloads. The example shows initialization,
   mode transition, per-MAC observation, a 2 ms service loop, 16 ms input,
   beacon refresh, retry and cancellation. Keep work out of IRQ handlers.
4. On the guest, decodeGuestBoot checks structure, build, channel, nonce
   and CRC. Use the host MAC and nonce to join your own app if applicable.
   The example merely prints them, not a complete game-room implementation.
5. For normal local play, Transport provides setCallbacks, setSession,
   setPeerSession, queue, input and tick. Map endpoints to AIDs or your own
   peer handles (0–15); enforce one host plus seven participants in your
   app; apply application-level admission, version checks and timeouts.
   Callbacks must reject invalid/foreign packets. A CRC is not encryption
   or authentication. Send callback must return false when the radio
   cannot queue a frame. Never acknowledge data not received.

## API map

| Source | Purpose |
| --- | --- |
| download_play.hpp | Bundle parser, guest binding, individual sender |
| download_broadcast.hpp | One-to-seven receivers, per-MAC state, selected AID mask |
| download_pacing.hpp | Packet budget, timed retries/backoff and recovery |
| download_cadence.hpp / clock.hpp | wrapping time/deadline helpers |
| station_codec.hpp | C++ guest decompression/validation |
| transport.hpp | reliable 160-byte object fragment transport, 20,512-byte maximum |
| vendor/dswifi/ | driver headers and paired ARM7/ARM9 source |
| tools/ | Python package creation, inspection/refresh, resource embedding |
| tests/ | portable device substitutes, receiver reconstruction, corruption/loss tests |

The host example starts its own isolated no-IP radio configuration and
uses Timer3; if integrating a different stack, verify timer ownership,
interrupts and memory. Avoid multiple Wifi_Update calls in IRQ or concurrent
contexts. Complete/cancel transfer, drain pending CMD credit, wait for actual
radio idle and release payload before starting gameplay. The guest should
not embed the host bundle. The SDK transport is the game protocol v10; change
application IDs and protocol version if integrating an unrelated project.

No production SDK API/ABI stability is promised in v0.1.0.
