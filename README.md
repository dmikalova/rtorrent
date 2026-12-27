# rtorrent

The rTorrent image that den runs: upstream
[rakshasa/rtorrent](https://github.com/rakshasa/rtorrent), built from its
release tarballs. Upstream publishes no image.

- **Image:** `ghcr.io/dmikalova/rtorrent:<version>`. The tag is this repo's
  release version, not the rTorrent version. The `RTORRENT_VERSION` build
  argument in the `Dockerfile` pins rTorrent and libtorrent, and Renovate
  bumps it.
- **XML-RPC:** built with upstream's tinyxml2 backend. Open the RPC on a unix
  socket with `network.scgi.open_local`, never on a TCP port: the RPC can run
  shell commands.
- **User:** UID 1000, to match den's login user under `--userns=keep-id`.
- **Config:** mount the rc file at `/config/rtorrent.rc`. The image runs
  `rtorrent -n -o system.daemon.set=true -o import=/config/rtorrent.rc`, with
  no curses UI. Override the command to import another path.

## Test it

```sh
podman build -t localhost/rtorrent:test .
podman run --rm localhost/rtorrent:test -h | head -1
```

A minimal rc with `network.scgi.open_local = /rpc/rtorrent.sock`, and a
`system.client_version` XML-RPC call over that socket, show the RPC works.
