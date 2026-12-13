# Changelog

Changes per released version, newest first. Versions are git tags; the
packages carry the same number.

## Unreleased

- `tools/install-from-source.sh`: builds and installs on a fresh 64-bit
  Raspberry Pi OS, choosing a build parallelism from installed memory,
  enables the overlay, delays `radioberry.service` by five seconds, and
  enables it at boot.
- The daemon polls the gateware's status every 50 ms while a client
  streams, so an external key or foot-pedal PTT on the key jack is
  reported to the client (Protocol 1 C0 bit 0, Protocol 2 High Priority
  status bit 0) even when the client sends no commands. The
  radio already keyed from the jack; the client now sees the state and
  enters MOX ([radioberryd](docs/daemon.md#sessions-and-transmit)).
- The daemon drives an N2ADR filter board (an MCP23008 at I2C address
  0x20 on `/dev/i2c-1`): it opens the board at start and sends it the
  client's Protocol 1 register 0x00 open-collector and Rx-antenna bits the
  way a Hermes-Lite 2 does, so the client's filter selection switches the
  board's relays. Over Protocol 1 these are the register 0x00 `DATA[23:17]`
  and `DATA[13]` bits; over Protocol 2 the High Priority open-collector
  byte (the Rx-antenna bit is not driven over Protocol 2)
  ([radioberryd](docs/daemon.md#filter-board)). The service gets the `i2c`
  group and `/dev/i2c-1`.
- Driver: after each gateware load it reads back AD9866 register 0x04,
  which sets the radio's 76.8 MHz clock, logs it, and repairs a wrong
  value (the AD9866 start-up again, then the gateware again). A user's
  10CL016 board on a Raspberry Pi 4 received at half the sample rate
  after a cold boot until a reboot; a lost write to that register is
  the suspected cause, not yet confirmed.
- Users report that the 10CL016 images of 0.8.0, unchanged, receive and
  transmit on 10CL016 boards on a Raspberry Pi 4 and on a 5; this project
  has no 10CL016 board to test on ([CL016](gateware/docs/cl016.md)). The package description names both
  FPGAs.
- [`LLMS.yaml`](LLMS.yaml): a map of the project for people and AI agents.
- Version string: a build from source counts from the newest release tag
  in the history (`tools/version.sh`); a build of 0.8.0 from `main`
  reported `v0.6.1-9-ge25e1e4`. Packages built from a tag were right.
- Documentation and the installed config: `frequency_ppm: 22.9` is one
  board's figure; every board needs its own
  ([Frequency calibration](docs/calibration.md)).

## 0.8.0 - 2026-11-30

- Documentation: `allow_pa` also gates the T/R lines on CN301 pins 3 and
  4, so a relay or external amplifier keyed from them needs it; the
  original software drove pin 3 on every transmission
  ([PA board](docs/pa.md#radioberry-cn301)).
- Gateware for the 10CL016, untested on hardware: an image for each board
  with six receivers, the receive filter's sample memories split by depth
  to fit its memory blocks. The driver loads the 10CL025 image and, when the
  FPGA rejects it, the 10CL016 image; the packages install and link both.
  `rbprobe` knows both images and `--identify` tries both. On the 10CL016
  the AD9866 transmit bus misses its setup timing
  ([CL016](gateware/docs/cl016.md)).

- `rbprobe` and the install report an install of the original RadioBerry
  software as a blocker, naming each of its files found: its loaded
  driver, its module in any kernel, its overlay, its unit (which overrides
  this package's), its init script, daemon and header. Nothing is
  removed. The install no longer starts the service while the original's
  unit overrides it.

- Packages: the install says when no driver was built for the running
  kernel (its headers missing, or the DKMS build failed) and what to do,
  instead of succeeding silently.

- Documentation rationalised: the Raspberry Pi 4 and 5 pages merged into
  [Requirements and boards](docs/platform.md); the gateware's plans,
  evaluations and rework records replaced by one page on the
  [radio core](gateware/docs/core.md) and one on
  [the board](gateware/docs/hardware-discovery.md).

## 0.7.0 - 2026-11-20

- Gateware: the radio core is this project's own, block by block, each
  checked against the Hermes-Lite 2 block it replaced; no Hermes-Lite 2
  or openHPSDR module is compiled into the images. They are 38 to 39%
  smaller than 0.6.1's (13 267 to 13 961 logic elements against 21 903 to
  22 607) and leave 8 of the 66 memory blocks free; every seed swept
  meets timing on both. Receive: one shared folded filter, pruned CIC
  decimators with no DC offset, and the ADC bus captured on its own clock
  about 100 ps later, which raises its worst timing margin from 0.010 to
  0.109 ns. Transmit: a CIC interpolator about half the size, a
  multiplier up-converter with dither in place of the CORDIC (spurs 5 to
  11 dB lower), a raised-cosine CW envelope (key clicks above -80 dB to
  1.7 kHz from the carrier, 5 kHz before). The image has its own
  registers; PureSignal and the gateware predistortion are gone.
- Driver: turns clients' Hermes-Lite 2 commands into the image's
  registers and computes the NCO phase words; it needs the new images
  (ID RBV3) and they need it.
- The key jack keys only with the transmit permission, so the keying
  watchdog stops it; `radioberryd`'s `jack_keying` (default off) lets it
  key while a client owns the radio, and the SoapySDR module the same
  while a program has the device open.
- Tests: the daemon and probe tests take ports no other socket holds, and
  the SoapySDR tests no longer read a loaded driver's sysfs. `ci-pi.sh`
  runs six gateware testbenches under Verilator where it is installed.

## 0.6.1 - 2026-11-18

- Driver (Raspberry Pi 5): transmit works after a gateware reload through
  sysfs `reload`. TX transfers still in flight are now completed before
  the PIO is closed; on 6.12 kernels each one closed in flight made every
  later TX transfer fail (`TX DMA submit failed: -110`) until the module
  was reloaded.
- Driver reports version 0.6.1 through the version ioctl too (0.6.0
  reported 0.5.0 there).
- Gateware images unchanged from 0.6.0.

## 0.6.0 - 2026-11-16

- SoapySDR module, `soapysdr-module-radioberry` (optional): receive on the
  gateware's receivers, transmit at 48 ksps, under `radioberryd`'s
  transmit rules. Build option `RADIOBERRY_BUILD_SOAPY`; package build
  profile `pkg.radioberry.nosoapy`.
- Packages: DKMS skips kernels older than 6.12 instead of failing the
  install, and the install names an unsupported running kernel.
- `rbprobe` reports the original project's SoapySDR module when it is
  installed.
- Gateware: the Hermes-Lite 2 core is built to the SystemVerilog standard
  through a patch applied at build time; both images are unchanged.
- Tests: `rbsoapytest`, the SoapySDR module on the radio; the OS and
  kernel test matrix with Raspberry Pi OS Bookworm results on the Pi 5.
- No Python in the repository.

## 0.5.0 - 2026-11-14

- New gateware, one image per board, both for the 10CL025: `rpi5-pio`
  (Raspberry Pi 5, RP1 PIO) and `rpi4-i2s` (Raspberry Pi 4, I2S into the
  PCM block with DMA). Both use a framed control protocol with a CRC, a
  keying register that clears itself unless renewed, read-back of board
  state, and link and transmit counters.
- Driver: loads the image for its board; on the Pi 4 it takes the PCM
  block and its pins itself, so `dtoverlay=radioberry` alone is enough on
  both boards. The receive clock hold, the CPU-clocked Pi 4 buses and the
  48-bit command path are gone. Sysfs `counters` and `tx_loopback`.
- `radioberryd`: transmit samples go to the radio only while keyed; no
  false RX stall when the first client starts after an idle period.
- Packages: no FPGA question; an upgrade installs both images and the
  plain overlay. The installed config sets `frequency_ppm: 22.9` and
  `realtime: false`.
- The 10CL016 is no longer supported.
- Removed: `rbload`, `rbbus`.
- `wsprrx`: example WSPR receive client, the sister of `ft8rx`; also
  decodes `.c2` files.
- Docs: frequency calibration procedure; Code of Conduct; README per
  component (driver, daemon, gateware); gateware review.
- Tests: 100% line coverage; all 11 Raspberry Pi OS 6.12 and 6.18
  kernels pass on both boards.

## 0.4.1 - 2026-11-11

- Driver: the Raspberry Pi 5 RP1 PIO path works on 6.12 kernels as on
  6.18.
- Packages: an upgrade loads the new driver in place of the running one.
- Docs: kernels page with the 6.12 and 6.18 differences and the tested
  kernels on both boards.

## 0.4.0 - 2026-11-11

- Raspberry Pi 4 support: one driver, overlay and package set for the
  Pi 4 and Pi 5. On the Pi 4 a kernel thread clocks the buses.
- Driver: RX moves only while run is set; `radioberryd` sets run only
  while a client streams, so an idle radio costs no CPU.
- Driver version follows the release version.
- `radioberryd`: the RX ring's consumer sleeps instead of spinning;
  Protocol 1 TX buffer latency at least 40 ms; one summary line per
  transmission.
- Packages: `i2c-dev` loaded at boot; systemd reloaded before the service
  restarts.
- `rbbus`: measures the CPU-clocked buses from userspace.

## 0.3.0 - 2026-11-10

- Debian packages `radioberry`, `radioberry-dkms` and `radioberry-dev`,
  installable from an apt repository; the driver builds through DKMS and
  the install asks for the FPGA type.

## 0.2.0 - 2026-11-09

- `radioberryd`: Protocol 2 receive and transmit; runs as
  `radioberry.service` with real-time threads; configuration in
  `/etc/radioberry/config.yaml`; every drive change logged while
  transmitting.
- Tools: `rbload`, `p1probe`, `p2probe`.
- Driver: checkpatch and sparse clean; tested under a debug kernel
  (KASAN, lockdep, kmemleak, UBSAN).
- CI: clang-tidy; GitHub Actions build, Codecov and CodeQL.
- Documentation restructured under `docs/`.

## 0.1.1 - 2026-11-09

- README: `ft8rx` is receive only.

## 0.1.0 - 2026-11-09

- Gateware: Hermes-Lite 2 RadioBerry PIO variants for the CL025 and
  CL016, built from source; the CL016 ships with a documented timing
  violation.
- Kernel driver for the Raspberry Pi 5 (RP1 PIO), overlay and ABI header;
  the gateware's RX lock-up worked around with the RX clock hold.
- `radioberryd`: Protocol 1 receive and transmit, one owning client,
  transmit and PA policy with fail-safes, frequency calibration, I/Q
  convention option.
- Tools: `rbprobe`, `rbcat`, `rbctl`; the driver hardware harness
  `rbdrivertest`; the Pi CI gate.
- `ft8rx`: example FT8 receive client.
- On air: FT8 received, transmitted and a contact completed through
  piHPSDR and WSJT-X.

## 0.0.1 - 2026-11-08

- Initial documentation, plan and licence.
