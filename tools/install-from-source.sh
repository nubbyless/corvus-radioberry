#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Build and install corvus-radioberry from source on a fresh 64-bit
# Raspberry Pi OS, then enable I2C and the RadioBerry overlay, install safe
# transmit defaults, delay radioberry.service, and enable it at boot.
#
# Run as the normal Pi user, not root:
#
#   curl -fsSL -o /tmp/install-radioberry.sh \
#     https://raw.githubusercontent.com/nubbyless/corvus-radioberry/local-install-script/tools/install-from-source.sh
#   less /tmp/install-radioberry.sh
#   sh /tmp/install-radioberry.sh
#
# Environment overrides:
#   RADIOBERRY_REPO       git URL (default: the fork with the fixes)
#   RADIOBERRY_BRANCH     git branch (default: pr/n2adr-filter-ptt)
#   RADIOBERRY_DIR        work tree (default: this repo, else ~/corvus-radioberry)
#   RADIOBERRY_JOBS       build parallelism (default: 2)
#   RADIOBERRY_DELAY      service start delay in seconds (default: 5)
#   RADIOBERRY_TESTS      1 to build and run tests (default: 0)
#   RADIOBERRY_CONFIGURE  0 to leave /etc/radioberry/config.yaml alone
#   RADIOBERRY_REBOOT     1 to reboot at the end
set -eu

repo=${RADIOBERRY_REPO:-https://github.com/nubbyless/corvus-radioberry.git}
branch=${RADIOBERRY_BRANCH:-pr/n2adr-filter-ptt}
jobs=${RADIOBERRY_JOBS:-2}
delay=${RADIOBERRY_DELAY:-5}
tests=${RADIOBERRY_TESTS:-0}
configure=${RADIOBERRY_CONFIGURE:-1}
reboot=${RADIOBERRY_REBOOT:-0}

usage() {
    cat <<'EOF'
Build and install corvus-radioberry from source on a fresh 64-bit
Raspberry Pi OS, then enable the overlay, apply safe first-run transmit
defaults, delay radioberry.service, and enable it at boot.

Usage: tools/install-from-source.sh [options]

Options:
  --branch NAME       git branch (default: pr/n2adr-filter-ptt)
  --dir DIR           work tree (default: this repo, else ~/corvus-radioberry)
  --jobs N            build parallelism (default: 2)
  --delay N           service start delay in seconds (default: 5)
  --tests             build and run tests
  --no-tests          skip tests (default)
  --configure         apply safe first-run transmit settings (default)
  --no-configure      leave /etc/radioberry/config.yaml alone
  --reboot            reboot at the end
  --no-reboot         do not reboot (default)
  -h, --help          show this help

Environment: RADIOBERRY_REPO, RADIOBERRY_BRANCH, RADIOBERRY_DIR,
RADIOBERRY_JOBS, RADIOBERRY_DELAY, RADIOBERRY_TESTS,
RADIOBERRY_CONFIGURE, RADIOBERRY_REBOOT.
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --branch) [ $# -ge 2 ] || { usage >&2; exit 2; }; branch=$2; shift 2 ;;
        --dir) [ $# -ge 2 ] || { usage >&2; exit 2; }; dir=$2; shift 2 ;;
        --jobs) [ $# -ge 2 ] || { usage >&2; exit 2; }; jobs=$2; shift 2 ;;
        --delay) [ $# -ge 2 ] || { usage >&2; exit 2; }; delay=$2; shift 2 ;;
        --tests) tests=1; shift ;;
        --no-tests) tests=0; shift ;;
        --configure) configure=1; shift ;;
        --no-configure) configure=0; shift ;;
        --reboot) reboot=1; shift ;;
        --no-reboot) reboot=0; shift ;;
        -h | --help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done

if [ "$(id -u)" -eq 0 ]; then
    echo "run this as the normal Pi user, not root" >&2
    exit 1
fi

case $jobs in
    '' | *[!0-9]*) echo "invalid jobs: $jobs" >&2; exit 2 ;;
esac
case $delay in
    '' | *[!0-9]*) echo "invalid delay: $delay" >&2; exit 2 ;;
esac
if [ "$tests" != 0 ] && [ "$tests" != 1 ]; then
    echo "RADIOBERRY_TESTS must be 0 or 1" >&2; exit 2
fi
if [ "$configure" != 0 ] && [ "$configure" != 1 ]; then
    echo "RADIOBERRY_CONFIGURE must be 0 or 1" >&2; exit 2
fi
if [ "$reboot" != 0 ] && [ "$reboot" != 1 ]; then
    echo "RADIOBERRY_REBOOT must be 0 or 1" >&2; exit 2
fi

packages="git ca-certificates build-essential cmake pkg-config device-tree-compiler
    linux-headers-$(uname -r) libliquid-dev libgpiod-dev libi2c-dev
    libyaml-cpp-dev nlohmann-json3-dev libspdlog-dev libsystemd-dev i2c-tools"
if [ "$tests" = 1 ]; then
    packages="$packages catch2"
fi

echo "== installing build dependencies"
sudo apt-get update
# The package list is intentionally split on whitespace.
# shellcheck disable=SC2086
sudo apt-get install -y $packages

default_dir=$HOME/corvus-radioberry
if [ -f "${0:-}" ]; then
    script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
    if git -C "$script_dir/.." rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        default_dir=$(git -C "$script_dir/.." rev-parse --show-toplevel)
    fi
fi
dir=${dir:-${RADIOBERRY_DIR:-$default_dir}}

if [ -d "$dir/.git" ]; then
    echo "== updating $dir ($branch)"
    git -C "$dir" fetch origin "$branch"
    current=$(git -C "$dir" branch --show-current || true)
    if [ "$current" != "$branch" ]; then
        if git -C "$dir" show-ref --verify --quiet "refs/heads/$branch"; then
            git -C "$dir" checkout "$branch"
        else
            git -C "$dir" checkout -b "$branch" --track "origin/$branch"
        fi
    fi
    git -C "$dir" pull --ff-only origin "$branch"
elif [ -e "$dir" ]; then
    echo "$dir exists but is not a git work tree" >&2
    exit 1
else
    echo "== cloning $repo ($branch) into $dir"
    git clone --branch "$branch" "$repo" "$dir"
fi

test_option=OFF
if [ "$tests" = 1 ]; then
    test_option=ON
fi

echo "== configuring and building (jobs=$jobs, tests=$test_option)"
cmake -S "$dir" -B "$dir/build" \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DRADIOBERRY_BUILD_TESTS="$test_option"
cmake --build "$dir/build" --parallel "$jobs"

if [ "$tests" = 1 ]; then
    ctest --test-dir "$dir/build" --output-on-failure
fi

echo "== installing"
sudo cmake --install "$dir/build"

echo "== enabling I2C and the RadioBerry overlay"
if command -v raspi-config >/dev/null 2>&1; then
    sudo raspi-config nonint do_i2c 0
else
    if ! grep -q '^dtparam=i2c_arm=on' /boot/firmware/config.txt; then
        echo 'dtparam=i2c_arm=on' | sudo tee -a /boot/firmware/config.txt >/dev/null
    fi
fi
if ! grep -qxF 'dtoverlay=radioberry' /boot/firmware/config.txt; then
    echo 'dtoverlay=radioberry' | sudo tee -a /boot/firmware/config.txt >/dev/null
fi

if [ "$configure" = 1 ]; then
    config=/etc/radioberry/config.yaml
    if [ ! -f "$config" ]; then
        echo "missing $config after install" >&2
        exit 1
    fi
    echo "== applying safe first-run transmit settings"
    if grep -q '^allow_tx: false$' "$config"; then
        sudo sed -i 's/^allow_tx:.*/allow_tx: true/' "$config"
    fi
    if grep -q '^drive_ceiling: 150$' "$config"; then
        sudo sed -i 's/^drive_ceiling:.*/drive_ceiling: 0/' "$config"
    fi
    sudo grep -E '^(allow_tx|allow_pa|drive_ceiling|jack_keying):' "$config"
fi

echo "== delaying radioberry.service by $delay seconds"
sudo install -d -m 0755 /etc/systemd/system/radioberry.service.d
printf '%s\n' '[Service]' "ExecStartPre=/bin/sleep $delay" |
    sudo tee /etc/systemd/system/radioberry.service.d/10-delay.conf >/dev/null
sudo chmod 0644 /etc/systemd/system/radioberry.service.d/10-delay.conf

echo "== enabling radioberry.service at boot"
sudo systemctl daemon-reload
sudo systemctl enable radioberry.service

if [ "$reboot" = 1 ]; then
    echo "== rebooting"
    sudo reboot
else
    cat <<EOF
== done

Reboot to load the overlay and start the service:
  sudo reboot

After it comes back, check:
  rbprobe
  systemctl status radioberry --no-pager
  journalctl -u radioberry -b --no-pager -n 50

drive_ceiling is 0 for a safe first boot. Edit /etc/radioberry/config.yaml
when you are ready to transmit.
EOF
fi
