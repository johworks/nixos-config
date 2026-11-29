# Private services on the NUC

Headscale coordinates the tailnet at `https://headscale.goobhub.org`. nginx
serves this public HTTPS endpoint using the existing ACME and Cloudflare DDNS
setup. DDNS creates a DNS-only A record for Headscale, which needs to receive
Tailscale's protocol upgrade directly. Clients can fall back to Tailscale's DERP
relays when a direct peer connection is unavailable.

Miniflux listens on loopback. The NUC's Tailscale client runs in userspace, and
Headscale allows traffic from devices enrolled under `john` to TCP port 8681 on
the `tag:rss` node. Traffic to the reader uses HTTP inside the WireGuard tunnel.
Miniflux uses the NUC's PostgreSQL instance and its scheduled database backups.

## First activation

Activate the production NUC from the [private household flake](private-household.md).
After activation, check that the coordination endpoint has a trusted certificate
and that the local reader is healthy.

```sh
curl --fail https://headscale.goobhub.org/health
curl --fail http://127.0.0.1:8681/healthcheck
```

If the first certificate order ran before public DNS became visible, check
`ddns-cloudflare.service` and then start
`acme-order-renew-headscale.goobhub.org.service` once the record resolves publicly.

On the NUC, create the Headscale user and enroll the NUC using a single-use key.

```sh
sudo headscale users create john
sudo bash <<'SH'
set -eu
umask 077
key_file=$(mktemp /run/headscale-rss.XXXXXX)
trap 'rm -f "$key_file"' EXIT
headscale preauthkeys create --tags tag:rss --expiration 10m > "$key_file"
tailscale up --login-server=https://headscale.goobhub.org \
  --hostname=rss --accept-dns=false --accept-routes=false \
  --auth-key="file:$key_file" --timeout=45s
SH
sudo headscale nodes list
```

Create the Miniflux account interactively while the service is running.

```sh
sudo -u miniflux env DATABASE_URL='user=miniflux host=/run/postgresql dbname=miniflux' \
  /run/current-system/sw/bin/miniflux -create-admin
```

## Enroll an iPhone

Install Tailscale from the App Store. In iOS Settings, open the Tailscale app
settings and set **Alternate Coordination Server URL** to
`https://headscale.goobhub.org`. Reopen Tailscale and sign in. Follow the
[Headscale iOS instructions](https://docs.headscale.org/usage/connect/apple/) if
the app already has a Tailscale account. Approve the iPhone by running the
registration command shown in the login page on the NUC as root, with
`--user john`. Keep the pending registration ID private.

With the VPN connected, open `http://rss.tail.goobhub.org:8681` in Safari and
sign in to Miniflux. Test once with Wi-Fi off, then disconnect Tailscale and
confirm a fresh request to the reader fails.
