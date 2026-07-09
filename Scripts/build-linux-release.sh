#!/bin/bash

set -eo pipefail

pushd "$(dirname "${BASH_SOURCE[0]}")/.." > /dev/null

BUILD_ARGS=(
	--product swiftformat
	--configuration release
	-Xlinker -S
)
MIMALLOC_LIBRARY_PATH=${MIMALLOC_LIBRARY_PATH:-/workspace/mimalloc-build/libmimalloc.a}

if [[ -z "$TARGETPLATFORM" ]]; then
	ARCH="$(uname -m)"
else
	if [[ "$TARGETPLATFORM" = "linux/amd64" ]]; then
		ARCH="x86_64"
	elif [[ "$TARGETPLATFORM" = "linux/arm64" ]]; then
		ARCH="aarch64"
	else
		echo "Unsupported target platform: $TARGETPLATFORM"
		exit 1
	fi
fi
BUILD_ARGS+=(--swift-sdk "${ARCH}-swift-linux-musl")

# To improve performance with musl, increase the stack size to 512KiB and
# replace musl's default allocator with mimalloc.
BUILD_ARGS+=(
	-Xlinker -z -Xlinker stack-size=0x80000
	-Xlinker --whole-archive
	-Xlinker "$MIMALLOC_LIBRARY_PATH"
	-Xlinker --no-whole-archive
)

swift build "${BUILD_ARGS[@]}"
