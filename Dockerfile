# syntax=docker/dockerfile:1

# Base image and static SDK have to be updated together.
FROM swift:6.0.3 AS builder
ARG MIMALLOC_VERSION=3.0.10
WORKDIR /workspace
RUN apt-get update && apt-get install -y --no-install-recommends cmake && rm -rf /var/lib/apt/lists/*
RUN swift sdk install \
	https://download.swift.org/swift-6.0.3-release/static-sdk/swift-6.0.3-RELEASE/swift-6.0.3-RELEASE_static-linux-0.0.1.artifactbundle.tar.gz \
	--checksum 67f765e0030e661a7450f7e4877cfe008db4f57f177d5a08a6e26fd661cdd0bd

COPY . /workspace
ARG TARGETPLATFORM
RUN if [ "$TARGETPLATFORM" != "linux/amd64" ] && [ "$TARGETPLATFORM" != "linux/arm64" ]; then \
		echo "Unsupported target platform: $TARGETPLATFORM"; \
		exit 1; \
	fi && \
	curl -sSfL "https://github.com/microsoft/mimalloc/archive/refs/tags/v${MIMALLOC_VERSION}.tar.gz" | tar xz && \
	cmake -S "mimalloc-${MIMALLOC_VERSION}" -B mimalloc-build \
		-DMI_BUILD_SHARED=OFF \
		-DMI_BUILD_STATIC=ON \
		-DMI_BUILD_OBJECT=OFF \
		-DCMAKE_BUILD_TYPE=Release && \
	cmake --build mimalloc-build --target mimalloc-static && \
	cp "mimalloc-${MIMALLOC_VERSION}/LICENSE" /workspace/LICENSE.mimalloc
RUN --mount=type=cache,target=/workspace/.build,id=build-$TARGETPLATFORM \
	./Scripts/build-linux-release.sh && \
	cp /workspace/.build/release/swiftformat /workspace

# https://github.com/nicklockwood/SwiftFormat/issues/1930
FROM scratch AS runner
COPY --from=builder /workspace/swiftformat /usr/bin/swiftformat
ENTRYPOINT [ "/usr/bin/swiftformat" ]
CMD ["."]
