// SPDX-License-Identifier: GPL-2.0-or-later
#include "device/filter_board.hpp"

#include <fcntl.h>
#include <linux/i2c-dev.h>
#include <spdlog/spdlog.h>
#include <sys/ioctl.h>
#include <unistd.h>

#include <cerrno>
#include <cstring>
#include <optional>
#include <string>

namespace radioberry::daemon {
namespace {

// MCP23008 registers: IODIR and GPIO (the output latch).
constexpr std::uint8_t kIodir = 0x00;
constexpr std::uint8_t kGpio = 0x09;
constexpr int kAddress = 0x20;

bool write_reg(int fd, std::uint8_t reg, std::uint8_t value) {
    const std::uint8_t buf[2] = {reg, value};
    return ::write(fd, buf, sizeof buf) == static_cast<ssize_t>(sizeof buf);
}

class N2adrBoard final : public FilterBoard {
public:
    explicit N2adrBoard(int fd) : fd_(fd) {}
    ~N2adrBoard() override {
        if (fd_ >= 0) {
            ::close(fd_);
        }
    }
    N2adrBoard(const N2adrBoard&) = delete;
    N2adrBoard& operator=(const N2adrBoard&) = delete;

    void config(std::uint8_t value) override {
        if (last_ == value) {
            return;
        }
        if (write_reg(fd_, kGpio, value)) {
            last_ = value;
            spdlog::debug("filter board: 0x{:02x}", value);
        } else {
            spdlog::warn("filter board at 0x20: write of 0x{:02x} failed: {}", value,
                         std::strerror(errno));
        }
    }

private:
    int fd_;
    std::optional<std::uint8_t> last_;
};

}  // namespace

std::uint8_t n2adr_byte(std::uint32_t data) {
    const auto c2 = static_cast<std::uint8_t>(data >> 16);  // DATA[23:16]
    const auto c3 = static_cast<std::uint8_t>(data >> 8);   // DATA[15:8]
    return static_cast<std::uint8_t>(((c3 & 0x20u) << 2) | ((c2 & 0xfeu) >> 1));
}

std::uint8_t n2adr_byte_from_oc(std::uint8_t open_collector) {
    return static_cast<std::uint8_t>((open_collector >> 1) & 0x7fu);
}

std::unique_ptr<FilterBoard> open_n2adr(int bus) {
    const std::string path = "/dev/i2c-" + std::to_string(bus);
    const int fd = ::open(path.c_str(), O_RDWR | O_CLOEXEC);
    if (fd < 0) {
        spdlog::debug("filter board: {} not opened: {}", path, std::strerror(errno));
        return nullptr;
    }
    if (::ioctl(fd, I2C_SLAVE, kAddress) < 0) {
        spdlog::warn("filter board: {} cannot select 0x{:02x}: {}", path, kAddress,
                     std::strerror(errno));
        ::close(fd);
        return nullptr;
    }
    // A missing board fails the IODIR write; the board then reads back as an
    // MCP23008 held in reset. Clearing IODIR and GPIO leaves the relays off.
    if (!write_reg(fd, kIodir, 0x00) || !write_reg(fd, kGpio, 0x00)) {
        spdlog::debug("filter board: no MCP23008 at 0x{:02x} on {}", kAddress, path);
        ::close(fd);
        return nullptr;
    }
    spdlog::info("N2ADR filter board: MCP23008 at 0x{:02x} on {}", kAddress, path);
    return std::make_unique<N2adrBoard>(fd);
}

}  // namespace radioberry::daemon
