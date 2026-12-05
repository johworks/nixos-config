# Matrix recovery

The production household flake retired Synapse and MatrixRTC in the tailnet cutover. Preserve their PostgreSQL data and backups for recovery.

If restoring the service, use a Matrix access token from an existing Synapse administrator for registration-token creation and password resets. There is no separate administrator token or configured email recovery. Deactivating with erasure changes what other users see and does not directly delete the database account.
