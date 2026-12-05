# Archer AX1450 recovery

The NUC manages the stock-firmware AP with the AX1450 module. Keep the original vendor configuration backup and dedicated key material outside Git in `.ax1450-private/`. The AP was tested in access-point mode with the NUC as gateway.

After an AP reboot, management SSH may wait until the 03:11 recovery window. A verified reboot on 19 October 2026 restored key-only management at the scheduled minute with Wi-Fi and AP mode intact. A listener failure during uptime has a shorter recovery window. Check the NUC's reconciliation and metrics units before assuming the AP dropped Wi-Fi.

Restoring an older configuration backup in the vendor UI overwrites the AP's persisted settings and removes the management customization. The restore reboots the AP and interrupts Wi-Fi. A firmware upgrade or factory reset can also erase the customization. Use the original backup for recovery, and account for Wi-Fi and AP settings before resorting to a factory reset.
