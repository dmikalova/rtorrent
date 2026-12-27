# rTorrent for den, built from upstream rakshasa/rtorrent. Upstream publishes
# no image. Each release carries the libtorrent and rtorrent tarballs of the
# same version, so one version pins both.
# renovate: datasource=github-releases depName=rakshasa/rtorrent
ARG RTORRENT_VERSION=0.16.32
ARG DEBIAN_VERSION=trixie-slim

FROM docker.io/library/debian:${DEBIAN_VERSION} AS build
ARG RTORRENT_VERSION

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      build-essential pkg-config ca-certificates curl \
      libcurl4-openssl-dev libssl-dev zlib1g-dev libncurses-dev; \
    rm -rf /var/lib/apt/lists/*

WORKDIR /src
RUN set -eux; \
    base="https://github.com/rakshasa/rtorrent/releases/download/v${RTORRENT_VERSION}"; \
    for p in libtorrent rtorrent; do \
      curl -fsSL "$base/$p-${RTORRENT_VERSION}.tar.gz" | tar -xz; \
    done

# libtorrent installs twice: into /usr/local so that rtorrent's configure finds
# it, and into /out for the final stage.
RUN set -eux; \
    cd "libtorrent-${RTORRENT_VERSION}"; \
    ./configure --prefix=/usr/local --disable-debug; \
    make -j"$(nproc)"; \
    make install; \
    make install DESTDIR=/out

# tinyxml2 is upstream's built-in XML-RPC backend, so no xmlrpc-c is needed.
# Flood speaks XML-RPC to it over the SCGI socket.
RUN set -eux; \
    cd "rtorrent-${RTORRENT_VERSION}"; \
    ./configure --prefix=/usr/local --disable-debug --with-xmlrpc-tinyxml2; \
    make -j"$(nproc)"; \
    make install DESTDIR=/out; \
    rm -rf /out/usr/local/include /out/usr/local/lib/pkgconfig /out/usr/local/lib/*.la; \
    strip /out/usr/local/bin/rtorrent /out/usr/local/lib/libtorrent.so.*.*

FROM docker.io/library/debian:${DEBIAN_VERSION}

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      ca-certificates libcurl4t64 zlib1g libncursesw6 libssl3t64; \
    rm -rf /var/lib/apt/lists/*

COPY --from=build /out/usr/local/ /usr/local/
RUN ldconfig

# UID 1000 matches den's login user, which the vpn pod maps with keep-id.
RUN useradd --uid 1000 --user-group --no-create-home --home-dir /config rtorrent
USER rtorrent
WORKDIR /config

# den mounts its rc at /config/rtorrent.rc. -n skips ~/.rtorrent.rc, and
# system.daemon.set runs without the curses UI, logging to stdout.
ENTRYPOINT ["rtorrent", "-n", "-o", "system.daemon.set=true"]
CMD ["-o", "import=/config/rtorrent.rc"]
