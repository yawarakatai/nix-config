# Security

This repository is public. Its security rests on keys held on YubiKeys and on
each host, not on hiding the configuration. This page records the decisions and
procedures that the code alone does not explain.

## YubiKeys

- Two YubiKeys (5 and 5C) are interchangeable: every secret and every
  authorization covers both, so carry one and keep the other as a backup.
- Both have a FIDO2 PIN and **Always Require UV** enabled
  (`ykman fido config toggle-always-uv`; check with `ykman fido info`). Every
  FIDO2 operation needs the PIN, including credentials created before the
  setting was enabled. Legacy U2F is disabled as a side effect.
- Eight wrong PIN attempts block FIDO2 until a reset, which destroys every FIDO2
  credential on that key (SSH keys, agenix master, passkeys). Keep the backup
  key's PIN known.

## Secrets (agenix-rekey)

- `secrets/master-key-5.pub` and `secrets/master-key-5c.pub` are
  `age-plugin-fido2-hmac` identities. They contain no secret: decryption needs
  the matching YubiKey, its PIN, and a touch.
- Sources in `secrets/*.age` are encrypted to the post-quantum
  (ML-KEM-768 + X25519) recipients listed in those files, because ciphertexts in
  a public repository can be collected now and decrypted later.
  `modules/security/agenix.nix` selects these recipients, and agenix-rekey's
  rage encrypts to them through `age-plugin-pq` from the `age` package.
- `secrets/rekeyed/<host>/` holds copies encrypted to each host's SSH Ed25519
  key. age has no post-quantum SSH recipient, so treat these as eventually
  decryptable; rotating values bounds the damage.
- Desktops share `user-password`; `dayo` uses `user-password-dayo`, so a
  network-facing host never holds the desktop password hash. Hashes are yescrypt
  (`mkpasswd -m yescrypt`).
- A host that imports `modules/syncthing/identity.nix` (today `desuwa`,
  `nanodesu`, and `kamo`) gets its Syncthing `key.pem` from
  `secrets/syncthing-key-<host>.age` and its public `cert.pem` from
  `hosts/<host>/syncthing-cert.pem`, so a reinstall keeps the device ID that
  peers list in `modules/syncthing/home.nix`. To add a host, encrypt its
  existing `~/.local/state/syncthing/key.pem` as in "Replace a value", copy its
  `cert.pem`, and import the module from the host. Verified on `desuwa`,
  `nanodesu`, and `kamo`: the SHA-256 of the certificate's DER encoding, base32-encoded,
  matches its listed ID once the check characters are removed.
- `agenix rekey` skips hosts without
  `hosts/<host>/generated/ssh_host_ed25519_key.pub`; `install-host` creates the
  key and rekeys the host.

### Use a secret

Set `age.secrets.<name>.rekeyFile` to the master-encrypted source in
`secrets/`, as the existing modules do. Do not point `age.secrets.<name>.file`
at it: `file` bypasses agenix-rekey, so the host can fail activation with
`age: error: no identity matched any of the recipients` even though the build
succeeds. Applications read `config.age.secrets.<name>.path` at runtime.

Track a new source file in Git so the flake can see it, run
`nix develop -c agenix rekey`, and track the generated
`secrets/rekeyed/<host>/*-<name>.age` before building or switching. Until then,
evaluation reports the rekeyed secret as missing. Never add plaintext to Git.

### Replace a value

Run `nix develop -c agenix edit secrets/<name>.age`, then
`nix develop -c agenix rekey`. Both need a YubiKey PIN and touch; rekeying may ask
once per secret and host.

`agenix edit -i FILE` refuses to overwrite an existing secret. To replace one
from a file, encrypt it directly, keeping the plaintext on tmpfs
(`$XDG_RUNTIME_DIR`):

```bash
nix shell --inputs-from . nixpkgs#age -c sh -c '
  age -r "$(grep -o "age1pq1[a-z0-9]*" secrets/master-key-5.pub)" \
      -r "$(grep -o "age1pq1[a-z0-9]*" secrets/master-key-5c.pub)" \
      -o "secrets/$1.age" "$2"' _ <name> <plaintext-file>
```

### Replace a master key

Old ciphertexts stay in Git history and still open with the old identity, so
re-encrypting alone protects only future values.

1. Generate a new identity with that YubiKey inserted:
   `age-plugin-fido2-hmac -g > secrets/master-key-<key>.new`. Require a PIN and
   accept a separate identity.
2. Decrypt each source with the old identity and encrypt it to the new
   recipients.
3. Give secrets new values where possible (passwords, tokens), because history
   still holds the old ones.
4. Replace the identity files, run `agenix rekey`, switch every host, and revoke
   the old tokens.

## SSH

- User keys are resident `ed25519-sk` keys, one per YubiKey, created with
  `-O resident -O verify-required -O application=ssh:nix-config`. Their public
  keys are in `secrets/keys.nix`. agenix delivers the key handles to NixOS
  hosts; elsewhere, `ssh-keygen -K` exports them (see [portable.md](portable.md)).
- `sshd` accepts public keys only, refuses root, and sets
  `PubkeyAuthOptions verify-required`, so a FIDO key used without a PIN is
  refused. Non-FIDO keys, such as backup clients' host keys, are unaffected.
- Host keys come from `install-host` and survive reinstalls. The SSH client
  pins them in `~/.ssh/known_hosts_managed` with a per-host `HostKeyAlias`, so
  `ssh -o HostKeyAlias=<host> <address>` verifies a host whose DHCP address
  changed. GitHub's key comes from `https://api.github.com/meta`.
- `ssh <host>` connects to `dayo` at its fixed `192.168.1.1` and to the
  desktops by their bare name, which Tailscale MagicDNS resolves through the
  search domain that `tailscaled` gives resolved. The tailnet's domain is
  therefore not in this public repository. A forged answer can only redirect
  the connection, which the pinned host key then refuses. The connection
  depends on Tailscale being up and logged in on both ends. Bare names have no other
  answer: LLMNR's port is closed on the desktops, and a lookup of `kamo` over
  LLMNR found nothing (December 2026).
- mDNS (`<host>.local`) was used until December 2026 and dropped because it
  failed intermittently with `Could not resolve hostname`. resolved answers a
  lookup for both address families from whichever mDNS scope replies first, so
  sometimes with only the IPv6 link-local address, and caches that. NixOS sends
  every glibc lookup through nscd (nsncd), which asks for both families even
  when the caller wants IPv4 only, so `AddressFamily inet` then found nothing;
  without it, `connect()` to the unscoped link-local address failed with
  `Invalid argument`. Seen from `desuwa`: `resolvectl query -4 kamo.local`
  always succeeded while `getent ahostsv4 kamo.local` failed, and strace showed
  `getent` asking `/var/run/nscd/socket`. Also rejected: closing mDNS over IPv6
  so only IPv4 answers arrive (works around resolved and nscd instead of
  avoiding them), and static DHCP leases with names on `dayo` (each NIC's MAC
  address to maintain).
- To rotate user keys: create new keys on both YubiKeys with the options above,
  store the handles in `secrets/yubikey-5-sk.age` and `secrets/yubikey-5c-sk.age`
  as in "Replace a value", update `secrets/keys.nix`, add the public keys to
  GitHub, switch every host, then remove the old keys from GitHub and delete the
  old resident credentials (`ykman fido credentials list`, then
  `ykman fido credentials delete <credential-id-prefix>`).

## Nix daemon

- Only `root` is a trusted user (enforced by a nix-unit test). Trusted
  users can import unsigned store paths and add substituters, which amounts to
  root without the sudo password.
- Any trusted key can sign any store path, so every host substitutes only
  from cache.nixos.org and trusts only its key (a nix-unit test in
  `modules/flake/tests.nix`). Adding a cache means changing that test and
  recording here why the cache is worth trusting with root on that host.
- `accept-flake-config` stays off and this flake sets no `nixConfig`: run by
  root, a flake's settings could add its own cache and key.
- Pushing unsigned paths to `dayo` therefore fails; `dayo` builds its own
  system (see [hosts/dayo/README.md](../hosts/dayo/README.md)).

## Desktops

Noctalia's clipboard history is excluded from backups and wiped whenever
Noctalia starts, so copied passwords do not persist across sessions.

## dayo

`dayo` is the network-facing router; its operations are in
[hosts/dayo/README.md](../hosts/dayo/README.md).

- **Exposure:** no port opens globally. Inbound IPv4 cannot reach the home
  behind the DS-Lite AFTR, the LAN has no IPv6 and `dayo` forwards none, and
  the firewall admits SSH, DNS, and DHCP on the LAN interface only. A nix-unit
  test enforces this, and the `dayo-router` VM test scans every router address
  from a simulated WAN and probes the LAN. nixos-fw also admits ports opened at
  runtime with `nixos-firewall-tool` on every interface, so the `wan-guard`
  table drops every new TCP or UDP connection from the WAN and the tunnel
  before nixos-fw sees it, except DHCPv6 replies; the VM test opens a port to
  check that the LAN reaches it and the WAN does not. Packets
  failing a strict reverse path check are dropped, and resolved sends no LLMNR
  or mDNS queries. The firewall fails closed: the WAN link is up only while
  nftables is active, which the VM test also checks.
- **WAN address:** the interface identifier comes from RFC 7217
  (`Token=prefixstable`), keyed by the persisted machine ID, which is not in
  the repository. Until December 2026 it was EUI-64, built from the WAN MAC
  that `hosts/dayo/system.nix` publishes to name the NICs, so anyone scanning
  the ISP's prefixes could find `dayo` with one probe per /64. The MAC stays in
  the configuration: it is visible only on the link to the ISP, and with
  `prefixstable` it is a hash input, not the secret. Changing the machine ID,
  for example by reinstalling, changes the address. The link-local address
  remains EUI-64, which only that link can see.
- **LAN router advertisements:** `dayo` ignores them (`IPv6AcceptRA = false`
  on the LAN). networkd accepts RAs on any link without IPv6 forwarding, and
  `dayo` forwards no IPv6, so until December 2026 any LAN device could announce
  itself as a high-preference router, whose route (metric 512) would win over
  the WAN's (1024 at medium preference) and carry `dayo`'s own IPv6: DNS over
  TLS, time sync, and possibly the DS-Lite tunnel. A nix-unit test pins the
  setting, and the `dayo-router` VM test has the LAN client send such an RA.
- **Ping:** `dayo` answers no echo request from the WAN or the tunnel, so
  probes get no reply at all; the LAN can still ping it. nixpkgs'
  `allowPing = false` was not enough: it covers only IPv4, and its input chain
  accepts every ICMPv6 echo, so `wan-guard` drops echo requests first.
  Other ICMPv6 types still pass, because NDP and Packet Too Big keep the uplink
  and the DS-Lite tunnel working. The address is still known to the ISP and to
  every server `dayo` contacts.
- **SSH:** only keys declared in the configuration log in;
  `~/.ssh/authorized_keys` is ignored, so a foothold cannot plant a login key.
  `AllowUsers` admits only the admin and `borg`, the backup repositories'
  user, so a key declared for any other account is refused, and only `wheel`
  may run sudo (`execWheelOnly`).
- **Backups:** each client's borg repository is append-only, reached through
  the existing SSH server, and authenticated by the client's host key. Clients
  encrypt with `repokey-blake2`, so `dayo` never holds a passphrase. Each
  passphrase is generated by `agenix generate` and encrypted to the masters, so
  a YubiKey recovers it from Git if the client is lost. `borg compact` also
  applies deletions a compromised client requested, so check the archive list
  from a client before running it.
- **Ephemeral root:** `/` is a tmpfs, so anything planted outside `/nix`, such
  as in a home directory or `/etc`, is gone after a reboot. A root foothold can
  still persist through `/nix`, `/boot` (there is no Secure Boot), or the state
  kept in `/nix/persist`.
- **Disk encryption:** none. An unattended router cannot unlock a disk at boot
  and the board has no TPM. Physical theft exposes `dayo`'s host key and
  therefore only `dayo`'s own secrets.
- **DNS rebinding:** a web page can point its own public name at a LAN
  address and then talk to LAN devices from the browser. LAN clients therefore
  ask unbound, which forwards to resolved and removes private addresses
  (RFC 1918, loopback, link-local, ULA, and the DS-Lite range) from answers;
  `dayo`'s own name answers with its LAN address. `100.64.0.0/10` passes, because
  public names may point at Tailscale addresses on purpose. unbound listens on
  the LAN address only and answers only `192.168.1.0/24`. The `dayo-router` VM
  test resolves a public name that points into the LAN.
