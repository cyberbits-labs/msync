#!/bin/bash

set -euxo pipefail

cd $(dirname $0)

# Run Shellcheck first
shellcheck -o all ./msync

# Remove any previous coverage
rm -rf coverage

# Test with --help
bashcov -- ./msync --help || true

# Test happy path
bashcov --mute -- ./msync rsync://rsync.cyberbits.eu/ruby/ /tmp/msync/ --dry-run --temporary-directory /tmp

# Test with SSL/TLS enabled
bashcov --mute -- ./msync --ssl rsync://rsync.cyberbits.eu/ruby/ /tmp/msync/ --dry-run --temporary-directory /tmp

# Test with --last-update-url
bashcov -- ./msync rsync://rsync.cyberbits.eu/archlinux/ /tmp/msync/ --dry-run --quiet --last-update-url https://mirror.cyberbits.eu/archlinux/lastupdate --last-update-sync lastsync --random-delay 1 --warning-timeout 30 --temporary-directory /tmp

# Test retries with exponential backoff against an unreachable upstream (must fail after retrying)
if bashcov --mute -- ./msync rsync://127.0.0.1:1/unreachable/ /tmp/msync/ --skip-connection-check --retries 2 --retry-delay 1 --retry-max-delay 1 --temporary-directory /tmp; then
    echo "Expected sync against unreachable upstream to fail"
    exit 1
fi

# Test invalid retry options are rejected
if bashcov --mute -- ./msync rsync://127.0.0.1:1/unreachable/ /tmp/msync/ --retries foo --temporary-directory /tmp; then
    echo "Expected invalid --retries to be rejected"
    exit 1
fi
