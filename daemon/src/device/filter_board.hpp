// SPDX-License-Identifier: GPL-2.0-or-later
//
// The N2ADR filter board: an MCP23008 on the Raspberry Pi's I2C bus, driven
// the way the Hermes-Lite 2 gateware drives it. A client sets the openHPSDR
// open-collector outputs and the Rx-antenna bit (Protocol 1 register 0x00,
// or the Protocol 2 High Priority open-collector byte); the HL2 sends them
// to the board as one byte and the board one-hot switches its low-pass and
// high-pass filter relays.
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
    // The byte for the board's MCP23008 GPIO output latch: bits 6 to 0 are
    // the openHPSDR open-collector outputs and bit 7 the Rx antenna.
    virtual void config(std::uint8_t value) = 0;
};

// The byte the Hermes-Lite 2 sends the N2ADR board for a Protocol 1 register
// 0x00 DATA word: DATA[23:17] (openHPSDR open-collector outputs) as bits 6
// to 0, and DATA[13] (openHPSDR Rx antenna) as bit 7
// (https://github.com/softerhardware/Hermes-Lite2/wiki/Protocol).
std::uint8_t n2adr_byte(std::uint32_t data);

// The byte the Hermes-Lite 2 sends the N2ADR board for a Protocol 2 High
// Priority open-collector byte, which clients send as the outputs shifted
// left by one (bits 7 to 1): outputs 6 to 0 become bits 6 to 0. The optional
// Rx-antenna pad (bit 7) is not driven over Protocol 2.
std::uint8_t n2adr_byte_from_oc(std::uint8_t open_collector);

// The N2ADR board at I2C address 0x20 on /dev/i2c-<bus>, set up with all
// pins as outputs and low; or nullptr, with the reason logged, if the bus
// cannot be opened or no MCP23008 answers.
std::unique_ptr<FilterBoard> open_n2adr(int bus = 1);

}  // namespace radioberry::daemon
