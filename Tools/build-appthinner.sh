#!/usr/bin/env bash

#
# Script: build-appthinner.sh
# Usage: Tools/build-appthinner.sh <output path>
#
# Compiles AppThinner from Tools/AppThinner/main.swift into a native binary for
# this Mac, written to <output path>. Call it from an app's Storm bundle Run
# Script phase straight from Xcode's package checkout (see RunScript.txt):
#
#   bash "${BUILD_DIR%/Build/*}/SourcePackages/checkouts/ThunderCloud/Tools/build-appthinner.sh" "${PROJECT_DIR}/AppThinner"
#
# It calls swiftc on the single source file rather than `swift build`, so it does
# not resolve ThunderCloud's package graph or write a .build folder into Xcode's
# read-only checkout. It only compiles when the binary is missing, older than the
# source, or not built for this Mac's architecture, so it is cheap on every build.
#

# Set defaults
set -o nounset -o errexit -o pipefail

# ============================== Constants ==============================

# Get directory path of this script
DIR="$(cd "$( dirname "${BASH_SOURCE[0]}" )" >/dev/null 2>&1 && pwd)"

# AppThinner's single Foundation-only source file
SOURCE="${DIR}/AppThinner/main.swift"

# Where to write the binary
OUTPUT="${1:?usage: build-appthinner.sh <output path>}"

# Architecture of this Mac (arm64 on Apple silicon)
ARCH="$(uname -m)"

# ============================== Main ==============================

if [ ! -f "${SOURCE}" ]; then
    echo "error: build-appthinner.sh: AppThinner source not found at ${SOURCE}" >&2
    exit 1
fi

# Nothing to do if the binary is already up to date and runs on this Mac.
if [ -x "${OUTPUT}" ] && [ ! "${SOURCE}" -nt "${OUTPUT}" ]; then
    case " $(lipo -archs "${OUTPUT}" 2>/dev/null || true) " in
        *" ${ARCH} "*) exit 0 ;;
    esac
fi

echo "note: build-appthinner.sh: compiling AppThinner for ${ARCH}"

# Xcode run-script phases export the iOS target's SDKROOT, deployment targets and
# similar settings. Compile in a clean environment so swiftc builds a macOS tool,
# keeping DEVELOPER_DIR so the Xcode running the build supplies the toolchain.
# Write to a temporary file first so a failed or concurrent build never leaves a
# half-written binary at <output path>.
TEMPORARY_OUTPUT="${OUTPUT}.$$"
trap 'rm -f "${TEMPORARY_OUTPUT}"' EXIT

env -i \
    PATH="/usr/bin:/bin:/usr/sbin:/sbin" \
    HOME="${HOME:-}" \
    TMPDIR="${TMPDIR:-/tmp}" \
    ${DEVELOPER_DIR:+"DEVELOPER_DIR=${DEVELOPER_DIR}"} \
    xcrun --sdk macosx swiftc -O -swift-version 5 "${SOURCE}" -o "${TEMPORARY_OUTPUT}"

mv -f "${TEMPORARY_OUTPUT}" "${OUTPUT}"
