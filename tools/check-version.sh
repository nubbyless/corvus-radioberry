#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Checks tools/version.sh in a scratch repository whose history makes plain
# `git describe` name an older release: v0.1.0 (annotated) at the end of a
# long line of commits, v0.2.0 (lightweight, as release tags are made) on a
# short branch, the two merged. Run from anywhere inside the repository.
set -eu

version="$(git rev-parse --show-toplevel)/tools/version.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

g() {
    git -C "$work" -c user.name=check -c user.email=check@example.invalid \
        -c commit.gpgsign=false -c tag.gpgsign=false "$@"
}

failed=0
expect() {
    if [ "$2" = "$3" ]; then
        echo "ok: $1"
    else
        echo "FAILED: $1: expected '$2', got '$3'"
        failed=1
    fi
}

g init -q -b main
echo 1 >"$work/file"
g add file
g commit -q -m root
expect "no release tag" "$(g rev-parse --short HEAD)" "$(sh "$version" "$work")"

for i in 1 2 3 4 5; do
    g commit -q --allow-empty -m "long $i"
done
g tag -a v0.1.0 -m v0.1.0
expect "at an annotated tag" v0.1.0 "$(sh "$version" "$work")"

g checkout -q -b short HEAD~5
g commit -q --allow-empty -m short
g tag v0.2.0
expect "at a lightweight tag" v0.2.0 "$(sh "$version" "$work")"

g checkout -q main
g merge -q --no-ff -m merge short
g tag archive/old
head=$(g rev-parse --short HEAD)
plain=$(g describe --tags --match 'v[0-9]*')
expect "plain describe names the older release (the case guarded against)" \
    "v0.1.0" "${plain%%-*}"
expect "after the merge, the newest release" "v0.2.0-6-g$head" "$(sh "$version" "$work")"

echo 2 >"$work/file"
expect "changed files" "v0.2.0-6-g$head-dirty" "$(sh "$version" "$work")"

if sh "$version" "$work/.git" >/dev/null 2>&1; then
    expect "outside a work tree" "non-zero exit" "exit 0"
else
    echo "ok: outside a work tree"
fi

if [ "$failed" -ne 0 ]; then
    exit 1
fi
echo "version string: ok"
