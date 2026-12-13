// SPDX-License-Identifier: GPL-2.0-or-later
#include "device/filter_board.hpp"

#include <catch2/catch_test_macros.hpp>

using radioberry::daemon::n2adr_byte;
using radioberry::daemon::n2adr_byte_from_oc;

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

TEST_CASE("the Protocol 2 open-collector byte maps to the N2ADR byte") {
    // piHPSDR sends the openHPSDR open-collector outputs shifted left by one
    // (OCrx << 1), so output 0 is bit 1 and output 6 is bit 7.
    CHECK(n2adr_byte_from_oc(0x00) == 0x00);
    CHECK(n2adr_byte_from_oc(0x02) == 0x01);  // output 0 -> bit 0
    CHECK(n2adr_byte_from_oc(0x80) == 0x40);  // output 6 -> bit 6
    CHECK(n2adr_byte_from_oc(0xfe) == 0x7f);  // every output
    // The board's Rx-antenna bit (bit 7) is not driven over Protocol 2.
    CHECK(n2adr_byte_from_oc(0x01) == 0x00);
}
