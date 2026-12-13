# Status

| Component | Directory | Working | Notes |
|---|---|---|---|
| Kernel driver `radioberry.ko`, overlay, ABI header | `driver/` | yes | Loads the board's gateware at boot; receive and transmit streams |
| Raspberry Pi 4 (I2S) | `driver/`, `gateware/` | yes | FT8 transmitted and spotted; receivers per rate in [Requirements and boards](platform.md) |
| Raspberry Pi 5 (RP1 PIO) | `driver/`, `gateware/` | yes | FT8 contacts; receivers per rate in [Requirements and boards](platform.md) |
| `radioberryd`, Protocol 1 | `daemon/` | yes | Hermes-Lite 2 dialect, receive and transmit, UDP and TCP; FT8 contacts with piHPSDR and WSJT-X |
| `radioberryd`, Protocol 2 | `daemon/` | yes | Receive and transmit; FT8 contacts with piHPSDR and WSJT-X; no wideband, diversity, PureSignal or radio-side CW keyer |
| `radioberry.service` | `daemon/` | yes | Unprivileged, options in `/etc/radioberry/config.yaml`, logs to the journal |
| SoapySDR module | `soapy/` | yes | Optional package; uses the driver directly, not `radioberryd` ([SoapySDR](soapy.md)) |
| Gateware for the 10CL025 | `gateware/` | yes | One image per board, built from source |
| Gateware for the 10CL016 | `gateware/` | yes | One image per board, six receivers; users report it receiving and transmitting on both boards; the project has no 10CL016 board; the AD9866 transmit bus misses its setup timing ([CL016](../gateware/docs/cl016.md)) |
| Platform probe `rbprobe` | `tools/rbprobe/` | yes | Host, boot, driver, gateware, FPGA, PA board and daemon state; text, JSON or YAML |
| Stream tool `rbcat` | `tools/rbcat/` | yes | Receive streams and measurements without the daemon |
| Command tool `rbctl` | `tools/rbctl/` | yes | Single gateware commands; anything that can transmit needs `--allow-tx` |
| Protocol test clients `p1probe`, `p2probe` | `tools/protoprobe/` | yes | Discovery, receive and zero-drive transmit checks over Protocol 1 and 2 |
| Example FT8 client `ft8rx` | `examples/ft8/` | yes | Receive only, Protocol 1 or 2; optional build |
| Example WSPR client `wsprrx` | `examples/wspr/` | yes | Receive only, Protocol 1 or 2, or `.c2` files; optional build |

Measurements behind each row: [Test results](testing.md). Open work, in
order:
[TODO/ACTIVE.md](https://github.com/tomdionysus/corvus-radioberry/blob/main/TODO/ACTIVE.md).
