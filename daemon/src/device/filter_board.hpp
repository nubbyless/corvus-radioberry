// SPDX-License-Identifier: GPL-2.0-or-later
//
// The N2ADR filter board: an MCP23008 on the Raspberry Pi's I2C bus, driven
// the way the Hermes-Lite 2 gateware drives it. A client sets the
// openHPSDR open-collector outputs and the Rx-antenna bit in protocol
// register 0x00; the HL2 sends them to the board as one byte and the board
// one-hot switches its low-pass and high-pass filter relays.
//
// The board is optional. Without one fitted (or without /dev/i2c-<bus>),
// open_n2adr() returns nullptr and the daemon runs exactly as before.
#pragma once

#include <cstdint>
#include <memory>

namespace radioberry::daemon {

class FilterBoard {
public:
    virtual ~FilterBoard() = default;
    // A Protocol 1 register 0x00 (config) command's DATA word, C1..C4.
    virtual void config(std::uint32_t data) = 0;
};

// The byte the Hermes-Lite 2 sends the N2ADR board for a register 0x00 DATA
// word: DATA[23:17] (openHPSDR open-collector outputs) as bits 6 to 0, and
// DATA[13] (openHPSDR Rx antenna) as bit 7
// (https://github.com/softerhardware/Hermes-Lite2/wiki/Protocol).
std::uint8_t n2adr_byte(std::uint32_t data);

// The N2ADR board at I2C address 0x20 on /dev/i2c-<bus>, set up with all
// pins as outputs and low; or nullptr, with the reason logged, if the bus
// cannot be opened or no MCP23008 answers.
std::unique_ptr<FilterBoard> open_n2adr(int bus = 1);

}  // namespace radioberry::daemon
