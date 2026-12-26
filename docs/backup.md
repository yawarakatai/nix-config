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

The daily timer catches up after downtime. Successful backups trigger
retention of 7 daily, 4 weekly and 6 monthly archives. See
[append-only storage](security.md#dayo) before reclaiming space.

```sh
sudo systemctl start borgbackup-job-dayo.service
systemctl status borgbackup-job-dayo.service
systemctl list-timers borgbackup-job-dayo.timer
sudo journalctl -u borgbackup-job-dayo.service -n 40
```

Check for a successful exit and a new archive. An inactive service is normal
after completion. A failed job needs investigation even if an archive exists.

## Browse and restore without overwriting originals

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

## After losing desuwa

Recover the checkout with the original encrypted passphrase and use a master
YubiKey to rekey it for the replacement host. Update the desuwa SSH public
key on dayo through its NixOS configuration. Confirm dayo's host key and
mount, load the settings above and list the existing archives. Do not run
`borg init`. Restore and verify the files before recreating the local list
and resuming backups.
