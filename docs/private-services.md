# Headscale client recovery

Keep the existing Headscale enrollment when refreshing a client. A fresh server needs its household account and tagged NUC node enrolled before private services become reachable. Use a single-use key for the NUC and keep it out of command arguments and shell history.

On iPhone, open Tailscale's account menu, choose **Log in…**, then **Use custom coordination server** from the options menu. Enter the configured Headscale HTTPS URL and open the login page. Approve the pending device using its Auth ID on the NUC. Keep the pending ID private.

A fresh Miniflux database needs an interactive administrator account created as the service user. Verify client access with Wi-Fi disabled and that access stops when the tailnet disconnects.
