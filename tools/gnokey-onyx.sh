#!/bin/sh
# Run gnokey against the Onyx testnet from this VM.
#
# Why this wrapper exists: gnokey's RPC client (tm2) dials the remote
# directly and ignores the HTTP(S)_PROXY env vars, but this VM can only
# egress through a CONNECT proxy. So:
#   1. tools/rpc-tunnel.py listens on 127.0.0.1:443 and tunnels TCP to
#      rpc.onyx.testnets.gno.land:443 through the proxy (started here
#      if not already running).
#   2. gnokey runs inside a user+mount namespace where /etc/hosts is
#      bind-mounted to resolve the RPC host to 127.0.0.1 (/etc/hosts on
#      this VM is read-only). TLS stays end-to-end (SNI/cert correct).
#
# Usage: gnokey-onyx.sh <any gnokey args...>   (remote/chainid NOT included;
# add -remote https://rpc.onyx.testnets.gno.land:443 yourself as needed)
set -e
TOOLS_DIR=$(dirname "$0")
PROJECT_DIR=$(dirname "$TOOLS_DIR")
HOSTS_FILE=/tmp/hosts-onyx
printf '127.0.0.1 localhost rpc.onyx.testnets.gno.land\n::1 localhost ip6-localhost\n' > "$HOSTS_FILE"

# start tunnel if 127.0.0.1:443 is not listening
if ! (exec 3<>/dev/tcp/127.0.0.1/443) 2>/dev/null; then
  nohup python3 "$TOOLS_DIR/rpc-tunnel.py" >> "$PROJECT_DIR/../tunnel.log" 2>&1 &
  sleep 1
else
  exec 3>&- 3<&-
fi

exec unshare -rm bash -c '
mount --bind /tmp/hosts-onyx /etc/hosts
export PATH="$HOME/local/go/bin:$HOME/go/bin:$PATH"
exec gnokey "$@"
' _ "$@"
