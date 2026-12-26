#!/usr/bin/env bash
# verify.sh: check the machine against the setup (same as ./bootstrap.sh --verify).
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/bootstrap.sh" --verify
