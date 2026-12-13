# Requirements and boards

- Raspberry Pi 4 Model B or Raspberry Pi 5, running Raspberry Pi OS
  (Debian 13 trixie, 64-bit) with a 6.12 or 6.18 kernel (`rpt-rpi-v8` on
  a Pi 4, `rpt-rpi-2712` on a Pi 5); the tested kernels are in
  [Kernels](kernels.md).
- RadioBerry 2.x HAT: AD9866 front end, 0 to 30 MHz, with an Intel
  Cyclone 10 LP 10CL025 FPGA (marked `10CL025YE144C8G`) or 10CL016
  (`10CL016YE144C8G`). Each FPGA has its own image, both with six
  receivers; the driver picks the one the FPGA accepts
  ([CL016](../gateware/docs/cl016.md)).
- Optional: the AURSINC "RadioBerry Preamp Board V2" (PCB marked PA5W V2)
  stacked on the RadioBerry, 1.5 to 3.5 W output ([PA5W V2](pa.md)).

The driver works only with this project's gateware, installed with it;
the original software's images do not work with it
([Coming from the original software](original-software.md)).

The same packages and overlay serve both boards. The driver uses SPI0,
I2C1 and GPIO 13, 22, 24, 26 and 27 to load and control the FPGA, and
these for the samples:

| | Raspberry Pi 4 | Raspberry Pi 5 |
|---|---|---|
| Link | I2S into the PCM block, the FPGA as clock master, DMA | two RP1 PIO state machines with DMA, through the stock `rp1-pio` driver; no kernel patches |
| GPIO | 18 to 21 | 4, 5, 6, 12, 18 to 21, 25 |
| Receive capacity | about 1.54 million values per second: six receivers at 96 ksps, four at 192 or two at 384 | about 2.37 million values per second: six receivers at 192 ksps or three at 384 |
| Notes | leave `dtparam=i2s=on` and audio HAT overlays out of `config.txt`: the driver uses the PCM block itself | driver parameters `rx_clkdiv` (default 2) and `tx_clkdiv` (8), the PIO clock dividers |

Asked for more receivers than its link carries at a rate, `radioberryd`
runs fewer and sends the rest as zero. On a Pi 4, piHPSDR with one
receiver at 192 ksps used at most 13% CPU ([Test results](testing.md)).
The common driver parameters are in [Kernel driver](driver.md).
