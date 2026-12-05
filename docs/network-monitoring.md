# Reading NUC network metrics

LAN clients are trusted with read access to the Grafana dashboard. Same-LAN traffic can stay on the switch, so router counters cannot account for each device. WAN traffic includes the NUC's own activity. Failed probes leave gaps, and an outage of the NUC also stops monitoring. A rolling 24-hour traffic estimate needs a full day of collection to cover the entire window.

AP traffic covers the main SSIDs. Transmit means AP to client and receive means client to AP. Retry rates are radio event rates rather than application packet-loss percentages. A missing weakest-client reading means no valid measurement was available. The channel-idle score is omitted because its firmware scale has not been verified. Root SSH can be unavailable after an AP reboot until the scheduled recovery fires.

Prometheus's block retention budget excludes WAL and head data. Actual disk use can exceed the configured size.
