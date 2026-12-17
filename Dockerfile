FROM debian:12 AS extract
ARG FULLVERSION=2.5.1.1
RUN apt-get update && apt-get install -y --no-install-recommends unzip libxml2-utils && rm -rf /var/lib/apt/lists/*
COPY grandMA3_stick_v${FULLVERSION}/ma /stick
WORKDIR /stick
# Same packet selection as routmoute/grandMA3-linux-installer: skip sys, arm and gma2 packets, install under /root
RUN xmllint -xpath '//GMA3/ReleaseFile/MAPacket[not(contains(@Type, "sys")) and not(contains(@Type, "arm")) and not(contains(@Type, "gma2"))]/@Destination' release_stick_v${FULLVERSION}.xml \
    | sed "s/ Destination=/mkdir -p /" | sed "s/home\/ma/root/" | sh -e \
 && xmllint -xpath '//GMA3/ReleaseFile/MAPacket[not(contains(@Type, "sys")) and not(contains(@Type, "arm")) and not(contains(@Type, "gma2"))]/@*[name()="Name" or name()="Destination"]' release_stick_v${FULLVERSION}.xml \
    | sed "s/ Destination=/ -d /" | tr -d "\n" | sed "s/ Name=/\nunzip -q -o /g" | sed "s/home\/ma/root/" | sh -e

FROM debian:13
ARG VERSION=2.5.1
RUN apt-get update && apt-get install -y --no-install-recommends \
        libgl1 libegl1 libgles2 libgl1-mesa-dri libglu1-mesa \
        libx11-6 libxext6 libxrandr2 libxi6 libxcursor1 libxinerama1 libxxf86vm1 libxrender1 libxfixes3 libxss1 \
        libasound2t64 libpulse0 libfontconfig1 libfreetype6 libglib2.0-0t64 libdbus-1-3 libudev1 libusb-1.0-0 \
        libatk1.0-0t64 libatk-bridge2.0-0t64 libatspi2.0-0t64 libavahi-client3 libavahi-common3 libgnutls30t64 \
        libnspr4 libnss3 libsdl2-2.0-0 libva2 libva-drm2 libva-x11-2 libxcomposite1 libxdamage1 libxkbcommon0 libxv1 libvulkan1 \
        mesa-vulkan-drivers x11-xserver-utils ca-certificates iproute2 \
    && rm -rf /var/lib/apt/lists/*
# NixOS' CDI spec mounts the NVIDIA libraries but not the Vulkan ICD file; without NVIDIA the loader skips it
RUN mkdir -p /usr/share/vulkan/icd.d && printf '%s\n' \
        '{"file_format_version": "1.0.1", "ICD": {"library_path": "libGLX_nvidia.so.0", "api_version": "1.3"}}' \
        > /usr/share/vulkan/icd.d/nvidia_icd.json
COPY --from=extract /root/MALightingTechnology /root/MALightingTechnology
ENV LD_LIBRARY_PATH=/root/MALightingTechnology/gma3_${VERSION}/shared/third_party \
    GMA3_BIN=/root/MALightingTechnology/gma3_${VERSION}/console/bin/app_gma3
# GMA3MCP bridge plugin (GrandMA3-mcp). DMXOut only sends (UDP to SacnServer on :5570), so nothing to expose for it.
EXPOSE 9200/tcp
CMD ["sh", "-c", "exec $GMA3_BIN HOSTTYPE=onPC"]
