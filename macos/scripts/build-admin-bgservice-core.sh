#!/bin/bash
set -euo pipefail

# The HiddifyTunnelCore Swift package is built only in hiddify-core (sing-ffi).
# Place it here via:
#   make macos-libs              # from hiddify-lib-macos.tar.gz
#   make build-macos-libs        # full local build (lipo + Swift package)
#   make build-lite-macos-libs   # host-arch dylib only; keeps an existing package

task_root="$(cd "$(dirname "$0")/../.." && pwd)"
task_package="$task_root/macos/Frameworks/HiddifyTunnelCore"

if [[ -f "$task_package/Package.swift" ]]; then
  echo "using $task_package"
  exit 0
fi

echo "error: missing macos/Frameworks/HiddifyTunnelCore (Swift package)" >&2
echo "  make macos-libs            # download from hiddify-core releases" >&2
echo "  make build-macos-libs      # full local build in hiddify-core" >&2
echo "  (lite builds reuse an existing package; download once with make macos-libs)" >&2
exit 1
