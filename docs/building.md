# Building from source

Most people install the packages ([Quickstart](quickstart.md)). To build
and install from source instead, on a Raspberry Pi 4 or 5 running
Raspberry Pi OS (Debian 13 trixie, 64-bit), from the repository root:

```
sudo apt install build-essential cmake pkg-config device-tree-compiler \
    linux-headers-$(uname -r) libliquid-dev libgpiod-dev libi2c-dev \
    libyaml-cpp-dev nlohmann-json3-dev libspdlog-dev libsystemd-dev catch2

cmake -S . -B build
cmake --build build -j
ctest --test-dir build
sudo cmake --install build
```

`cmake --install` creates the `radioberry` user and reloads udev and
systemd, but enables and starts nothing. Enable the driver and configure
as in the [Quickstart](quickstart.md), steps 2 and 3, then enable and
start the service:

```
sudo systemctl enable --now radioberry
```

To build the Debian packages instead, see [Debian packages](packaging.md).
The gateware images come prebuilt; building them needs an x86-64 machine
([gateware/README.md](https://github.com/tomdionysus/corvus-radioberry/blob/main/gateware/README.md)).
Each component's README describes building it on its own:
[driver](https://github.com/tomdionysus/corvus-radioberry/blob/main/driver/README.md),
[daemon](https://github.com/tomdionysus/corvus-radioberry/blob/main/daemon/README.md),
[SoapySDR module](https://github.com/tomdionysus/corvus-radioberry/blob/main/soapy/README.md).

## Build options

| Option | Effect |
|---|---|
| `-DKERNEL_RELEASE=` | build the module for another kernel (default: the running one); without that kernel's build tree the module is skipped with a warning |
| `-DRADIOBERRY_BUILD_MODULE=OFF` | skip the module |
| `-DRADIOBERRY_ABI_INCLUDE_DIR=/usr/local/include` | build the tools and daemon against the installed ABI header; configuration fails if its ABI version differs from the source tree's |
| `-DRADIOBERRY_BUILD_TESTS=OFF` | skip the unit tests (and the need for Catch2) |
| `-DRADIOBERRY_BUILD_EXAMPLES=ON` | build `ft8rx` and `wsprrx` |
| `-DRADIOBERRY_BUILD_SOAPY=ON` | build the [SoapySDR module](soapy.md); needs `libsoapysdr-dev` |

The sanitizer and coverage builds are presets in `CMakePresets.json`
([CONTRIBUTING.md](https://github.com/tomdionysus/corvus-radioberry/blob/main/CONTRIBUTING.md)).

## What `cmake --install` places

| What | Where |
|---|---|
| kernel module | `/lib/modules/<kernel>/updates/radioberry.ko` (then `depmod`) |
| overlay | `/boot/firmware/overlays/radioberry.dtbo` |
| gateware images | `/lib/firmware/radioberry-rpi5-pio.rbf`, `radioberry-rpi4-i2s.rbf` and their `-cl016` twins, and `/usr/local/share/radioberry/gateware/<image>/CL025/` and `CL016/` |
| ABI header | `/usr/local/include/radioberry_ioctl.h` |
| `rbprobe`, `rbcat`, `rbctl`, `p1probe`, `p2probe` | `/usr/local/bin/` |
| `radioberryd` | `/usr/local/sbin/` |
| `radioberry.service`, sysusers.d entry, udev rule | `/usr/local/lib/systemd/system/`, `/usr/local/lib/sysusers.d/`, `/usr/local/lib/udev/rules.d/` |
| `i2c-dev` loaded at boot | `/usr/local/lib/modules-load.d/radioberry.conf` |
| daemon config, if there is none | `/etc/radioberry/config.yaml` |
| SoapySDR module, with `RADIOBERRY_BUILD_SOAPY=ON` | `libradioberrySupport.so` in `SoapySDR/modules0.8/` under the install prefix's library directory |

A source install builds the module for one kernel only: after a kernel
update, build and install again. The packages rebuild it by DKMS
([Kernels](kernels.md)). To move from a source install to the packages,
see [Debian packages](packaging.md#replacing-a-source-install).
