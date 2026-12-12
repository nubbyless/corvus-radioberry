#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Prints the version of the git work tree it runs in, or DIR's: the newest
# release tag (vX.Y.Z, in version order) that HEAD contains, written as
# `git describe` writes it against that tag: v0.8.0 at the tag,
# v0.8.0-3-gabc1234 three commits later, -dirty appended when tracked files
# have changed. Plain `git describe` takes the tag with the fewest commits
# since it, which after a merge can be an older release. Without a release
# tag it prints the abbreviated commit. Exits non-zero outside a work tree.
#
#   tools/version.sh [DIR]
set -eu

if [ $# -gt 0 ]; then
    cd "$1"
fi
[ "$(git rev-parse --is-inside-work-tree 2>/dev/null)" = true ] || exit 1

tag=$(git tag --merged HEAD --list 'v[0-9]*' --sort=-version:refname | head -n 1)
if [ -n "$tag" ]; then
    exec git describe --tags --match "$tag" --dirty
fi
exec git describe --always --dirty
