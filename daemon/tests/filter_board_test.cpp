// SPDX-License-Identifier: GPL-2.0-or-later
#include "device/filter_board.hpp"

#include <catch2/catch_test_macros.hpp>

using radioberry::daemon::n2adr_byte;

TEST_CASE("the N2ADR byte is the HL2 open-collector outputs and Rx antenna") {
    // Register 0x00 DATA, C1..C4 big-endian: DATA[23:17] (openHPSDR
    // open-collector outputs) becomes bits 6 to 0, DATA[13] (Rx antenna)
    // bit 7.
    CHECK(n2adr_byte(0x00000000u) == 0x00);
    // DATA[17] -> bit 0 (lowest open-collector output).
    CHECK(n2adr_byte(0x00020000u) == 0x01);
    // DATA[23] -> bit 6 (highest open-collector output).
    CHECK(n2adr_byte(0x00800000u) == 0x40);
    // All seven open-collector outputs -> bits 6 to 0.
    CHECK(n2adr_byte(0x00fe0000u) == 0x7f);
    // DATA[13] -> bit 7 (Rx antenna).
    CHECK(n2adr_byte(0x00002000u) == 0x80);
    // Open collector and antenna together.
    CHECK(n2adr_byte(0x00fe2000u) == 0xff);
}
