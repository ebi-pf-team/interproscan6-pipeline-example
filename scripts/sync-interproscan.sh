#!/usr/bin/env bash
# Copy the InterProScan lib/, bin/ and assets/ files from the submodule into this pipeline.
#
# Nextflow only uses the lib/, bin/ and assets/ directories of the pipeline that is launched,
# not those of included workflows, so InterProScan's files must be copied here.
# Run this script again every time you update the InterProScan submodule.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IPS="${ROOT}/subworkflows/interproscan6"

if [[ ! -f "${IPS}/workflows/interproscan.nf" ]]; then
    echo "InterProScan submodule not found. Run: git submodule update --init" >&2
    exit 1
fi

# lib/ and assets/ only hold InterProScan files, so replace them completely
rm -rf "${ROOT}/lib" "${ROOT}/assets"
cp -r "${IPS}/lib" "${ROOT}/lib"
cp -r "${IPS}/assets" "${ROOT}/assets"

# bin/ also holds this pipeline's own scripts, so only copy InterProScan's scripts into it
mkdir -p "${ROOT}/bin"
cp -r "${IPS}/bin/." "${ROOT}/bin/"
rm -f "${ROOT}/bin/bin.iml"

# TEMPORARY FIX: InterProScan 6.0.3.0 calls Path.toURI() in parseAppsConfig(), which
# breaks PREPARE_INTERPROSCAN. Remove this step once the fix is in an InterProScan release.
sed -i 's/appsConfigFile\.toURI()/appsConfigFile.toUri()/' \
    "${ROOT}/lib/uk/ac/ebi/interpro/InterProScan.groovy"

echo "Copied InterProScan $(git -C "${IPS}" describe --tags --always) lib/, bin/ and assets/"
