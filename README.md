# msync

msync mirrors a repository from an rsync daemon (`rsync://`) into a local directory. It is meant to run unattended from a systemd timer or cron, and adds a few things on top of plain rsync:

- falls back to the next upstream when one is down;
- skips the full sync when the upstream's last-update file has not changed (`--last-update-url`);
- runs rsync at idle I/O priority and retries failed syncs with exponential backoff;
- uses `--delay-updates` and `--delete-delay`, so clients see as few half-updated files as possible during a sync.

Run `msync --help` for the options and examples.

## Protect the mount point

msync does not check that the destination filesystem is mounted. If the mount is missing, the destination path resolves to the directory underneath the mount point, and a sync would fill that filesystem (often the root filesystem) with a full copy of the mirror.

Prevent this by making the mount point immutable while nothing is mounted on it:

```bash
umount /srv/mirror
chattr +i /srv/mirror
mount /srv/mirror
```

With the immutable flag set, nobody, root included, can create anything in the directory while it is unmounted, so msync fails with "Operation not permitted" instead of writing to the wrong filesystem. A filesystem mounted on top of it is writable as usual. While nothing is mounted on it, `lsattr -d /srv/mirror` should show the `i` flag.

Notes:

- The flag must be set on the directory underneath the mount point, so set it while the filesystem is unmounted. Set while mounted, it applies to the root directory of the mounted filesystem instead: nothing new can be created directly in it, and the directory underneath stays unprotected.
- The flag does not apply to subdirectories: empty the directory underneath the mount point before setting it.
- Do the same for the temporary directory (`--temporary-directory`, `/srv/tmp` by default) if it lives on a separate mount.
- The flag is stored on that host's filesystem: set it on every new or reinstalled host.
