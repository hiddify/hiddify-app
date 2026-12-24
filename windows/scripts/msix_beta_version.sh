#!/bin/bash
# Gives the MSIX of a beta a version of its own: msix_beta_version.sh <tag> [make_config.yaml]
#
# The betas of 6.3.0 are all 6.3.0, and Windows does not install a package over another one with the
# same version. A beta gets the numbers right below its release, with the number of the beta last:
# above the release before, rising with each beta, and below its own release (6.3.0.0).
#   v6.3.1.b2 -> 6.3.0.2    v6.3.0.b2 -> 6.2.65535.2    v7.0.0.b2 -> 6.65535.65535.2
# The version of a release stays: the Microsoft Store wants its last number to be 0.
set -euo pipefail
tag="$1"
config="${2:-windows/packaging/msix/make_config.yaml}"

if [[ ! "$tag" =~ ^v([0-9]+)\.([0-9]+)\.([0-9]+)\.b([0-9]+)$ ]]; then
  echo "$tag is no beta: the MSIX version stays"
  exit 0
fi
major=$((10#${BASH_REMATCH[1]})) minor=$((10#${BASH_REMATCH[2]})) patch=$((10#${BASH_REMATCH[3]})) beta=$((10#${BASH_REMATCH[4]}))
if [ "$patch" -gt 0 ]; then
  version="$major.$minor.$((patch - 1)).$beta"
elif [ "$minor" -gt 0 ]; then
  version="$major.$((minor - 1)).65535.$beta"
else
  version="$((major - 1)).65535.65535.$beta"
fi
sed -i "s/^msix_version: .*/msix_version: $version/" "$config"
grep -qx "msix_version: $version" "$config" || { echo "::error::no msix_version in $config"; exit 1; }
echo "MSIX version of $tag: $version"
