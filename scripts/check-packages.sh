#!/bin/sh
# Compare the image's dpkg database with the requested packages. A successful
# build log or a packages.txt from a different ISO is not sufficient.
set -eu
status=$1
shift
awk '
    FILENAME == ARGV[1] {
        if ($1 == "Package:") package = $2
        if ($1 == "Status:" && $3 == "ok" && $4 == "installed") installed[package] = 1
        next
    }
    {
        sub(/#.*/, "")
        for (i = 1; i <= NF; ++i) {
            if (!installed[$i]) {
                print "Missing image package: " $i " (" FILENAME ")" > "/dev/stderr"
                failed = 1
            }
        }
    }
    END { exit failed }
' "$status" "$@"
