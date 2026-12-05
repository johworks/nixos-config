# Shared Beads state

The NUC owns the shared task database. Use the tracked connection metadata across clones and worktrees. Bootstrap, init, and Dolt push/pull are for other workflows. Give concurrent agents distinct actor identities if the wrapper cannot distinguish them.

The NUC is the sole schema migrator. Back up before upgrading Beads and update clients afterward because older clients can reject the newer schema. Clients need an authorized NUC SSH key and a trusted NUC host key.

Copy the scheduled Dolt backup off the NUC for disk-loss recovery. Its SQL backup captures history and working-set changes. Restore to a separate directory with the same Dolt version. Stop the server before replacing its database with a verified restored copy. Keep live `.dolt` internals untouched during recovery.
