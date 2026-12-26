# Backing up desuwa to dayo

## Choose what to save

Edit `~/.config/backup/paths` on desuwa. Put one existing directory name per
line, relative to your home. Use a direct child, starting with a letter, digit
or underscore and containing only letters, digits, underscores, dots or hyphens.
No shell syntax, comments, blank lines or symlink roots. Nested symlinks are
saved as links. Check external assets separately. Keep a copy of the list
outside the machine. A missing list, empty list or invalid entry stops the job
before pruning. Changes apply at the next run without a rebuild.

## First setup only

1. Check [dayo's mount](../hosts/dayo/README.md#backups) and confirm the
   desuwa repository directory is empty on the mounted disk. A connection
   error is never evidence of an empty repository.
2. Keep the original encrypted `secrets/borg-passphrase-desuwa.age` and
   a working master YubiKey available independently of desuwa. For a new
   installation run `direnv exec . agenix rekey --add-to-git` from the
   checkout and include the rekeyed file in Git before activating desuwa.
   Never regenerate the passphrase for an existing repository.
3. After activation, open a root shell on desuwa and load the connection
   settings as below. For a **confirmed empty, new** repository only, run
   `borg init --encryption=repokey-blake2` once. Exit the root shell.
   The timer cannot initialize a missing repository. If it fired early,
   start the job manually after initialization.
4. Run a backup and verify a restore below. Keep the originals.

## Run and check

The timer runs every three hours starting at midnight, local time. If the
machine was off, it catches up once at startup. A failed attempt waits for
the next scheduled run unless you start it manually. During a desktop session
Noctalia displays a failure notification. Check the journal for failures
before login. Borg keeps all archives from the last 24 hours, then 7 daily,
4 weekly and 6 monthly archives. See
[append-only storage](security.md#dayo) before reclaiming space.

```sh
sudo systemctl start borgbackup-job-dayo.service
systemctl status borgbackup-job-dayo.service
systemctl list-timers borgbackup-job-dayo.timer
sudo journalctl -u borgbackup-job-dayo.service -n 40
```

Check for a successful exit and a new archive. An inactive service is normal
after completion. A failed job needs investigation even if an archive exists.

## Browse with Yazi

Use a normal terminal on desuwa. The parent directory is private to root
and your account. Only root mounts the encrypted repository. FUSE needs
`allow_other` so your normal Yazi process can read it through that parent.
Leave the system-wide FUSE settings unchanged.

```sh
view=$(sudo mktemp -d /run/borg-view.XXXXXXXX) &&
sudo setfacl -m "u:$(id -un):rx" "$view" &&
sudo mkdir "$view/archives" &&
sudo bash -ec '
  set -a
  source /etc/borg/dayo.env
  set +a
  borg mount -o "ro,nodev,nosuid,noexec,allow_other,uid=$SUDO_UID" "$BORG_REPO" "$1"
' bash "$view/archives" &&
yazi "$view/archives"
```

Open an archive by date, then `home/USER`. Use `y` to copy an item and
`p` to paste it into an empty directory outside the mount. Verify the copy
before replacing anything. Avoid following links into the live filesystem.
Do not run Yazi with sudo. Finish copying, quit Yazi and unmount promptly
in the same shell. A mounted repository can block a scheduled backup.

```sh
sudo borg umount "$view/archives" && sudo rmdir "$view/archives" "$view"
```

If the terminal was closed, find the mount with `findmnt -t fuse` and
set `view` to the matching parent under `/run` before unmounting.
If busy, leave the mounted directory in all terminals and close viewers.

## Restore one file without Yazi

On desuwa, start a fresh root Bash shell. These settings point to the same
repository and passphrase file as the service.

```sh
sudo -i
set -a
source /etc/borg/dayo.env
set +a
borg list --short
```

Replace the two values below with an archive name and an exact file path
from its listing. Borg stores absolute paths without the leading slash.

```sh
archive='ARCHIVE'
borg list --short "::$archive" | less
file='home/USER/DIRECTORY/FILE'
restore=$(mktemp -d /var/tmp/borg-restore.XXXXXXXX) && cd "$restore" || exit 1
pwd
borg extract "::$archive" "$file" && cmp -- "$file" "/$file" && echo 'Files match'
exit
```

Use an unchanged regular file for the comparison. A deleted or edited original
cannot be checked this way. The restored copy remains under the printed
directory, accessible to root. Inspect it before copying anything back.
For a directory, use its listed path with `borg extract` in a fresh empty
directory and compare individual files. Never extract over your working tree.

## Recovery materials

The encrypted Borg key lives in the dayo repository (repokey). The
passphrase is encrypted separately in `secrets/borg-passphrase-desuwa.age`.
Keep a copy of the checkout off desuwa and retain either enrolled YubiKey
and its PIN. Ordinary backups need no touch. See [master identities](security.md#secrets-agenix-rekey).

An optional independent export protects against loss of the repository key.
From the root shell with the settings above, run
`borg key export "$BORG_REPO" /path/to/private-medium/desuwa.borgkey`
with a new destination on the chosen medium. The export remains encrypted
and still requires the original passphrase. Keep it out of Git. Never put
the decrypted passphrase in a file or command line.

## After losing desuwa

1. Restore the checkout containing the original encrypted passphrase and
   [install desuwa](install.md). With the replacement SSH host public key
   in the checkout, use an enrolled YubiKey, PIN and touch when the installer
   rekeys secrets. If doing this manually, use
   `direnv exec . agenix rekey --add-to-git`. Do not generate a new passphrase.
2. Update [dayo](../hosts/dayo/README.md#updates-and-deployment) from that
   checkout so its Borg account accepts the replacement SSH key. Verify
   the server key and backup mount. Leave the local paths list absent until
   the data is restored so the timer cannot prune archives.
3. On desuwa load the settings above and run `borg list --short`. Never
   initialize a replacement repository over the existing one. If the
   repository key itself is missing, recover from an independent export
   before proceeding.
4. Restore into an empty directory and verify the files, including external
   assets. Recreate the local list, run the job and check the new archive.
