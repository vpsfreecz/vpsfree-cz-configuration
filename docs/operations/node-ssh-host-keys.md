# SSH host keys for netbooted nodes

Run these commands as root from a trusted checkout of
`vpsfree-cz-configuration` on `build.vpsfree.cz`. Enter `nix develop`
to get the pinned `confctl` and OpenSSH tools. The scripts live in
[tools/](../../tools/). You can use them without deploying the build
machine. Update external callers to use these paths and machine names.

| Command | Scope |
| --- | --- |
| `./tools/generate-node-secrets` | Fill missing secrets for one node or rotate its SSH keys. |
| `./tools/install-ssh-host-keys` | Install SSH host keys on a running node and verify the ones sshd uses. |
| `./tools/update-node-secrets` | Copy template files to all node directories, overwriting existing values. |
| `./tools/upload-node-secrets` | Copy all secrets to the specified running nodes. |

Pass an exact machine name from `confctl ls`. The scripts look up the
FQDN for the secrets directory and remote connections each time they run.
Inventory changes take effect in the same shell. The generator and
installer each take one machine. Bulk upload accepts several, and
template update takes no arguments.

The generator and installer use the OpenSSH host key defaults from the
repository's pinned nixpkgs. The node channels currently use the same
defaults. The initrd has separate keys.

## Fill missing secrets

Use the same command for a new node or an existing node after an OpenSSH
upgrade. For example, to add the ML-DSA-44/Ed25519 pair on a staging node,
run the following commands on the build machine.

```sh
node=cz.vpsfree/nodes/stg/node1
./tools/generate-node-secrets "$node"
host=$(confctl ls -H -o host.fqdn "$node")
dir=/secrets/nodes/images/$host/secrets
ssh-keygen -lf "$dir/ssh_host_mldsa44_ed25519_key.pub"
```

The generator copies missing files from `/secrets/nodes/template`, leaves
existing values alone and creates missing key pairs. Keep all host keys
out of the template. The Nix builders read new private keys through the
`nixbld` group. Treat the resulting SquashFS images as secrets too.

If generation stops midway, rerun the plain command to derive missing
public keys from the stored private keys. If only a public key remains or
the pair disagrees, check the backup before replacing anything. Finish
generation successfully before building images.

## Publish the boot image

Select the node on the primary and both secondary PXE servers. Check the
selection and build from a fresh configuration revision. Changes to the
[secrets directory](../../cluster/cz.vpsfree/nodes/common/all.nix) alone
can leave a cached image in use.

```sh
confctl ls '*#stg/node1'
confctl build '*#stg/node1'
```

In the same checkout, compare the keys in each local image with the files
on the build machine before deploying. Run this in Bash with `unsquashfs`
available. Avoid concurrent builds or key changes in the same checkout.

```bash
(
  set -euo pipefail
  for carrier in build prg:apu brq:apu; do
    machine="cz.vpsfree:machines:$carrier#stg:node1"
    image=".confctl/generations/$machine/current/toplevel/root.squashfs"
    for file in "$dir"/ssh_host_*_key{,.pub}; do
      unsquashfs -cat "$image" "secrets/${file##*/}" | cmp -s - "$file"
    done
  done
  confctl deploy --generation current '*#stg/node1'
)
```

If a comparison fails, check the source directory and rebuild from a new
revision. After deployment, compare the new public fingerprint on each
carrier with the one on the build machine.

```sh
host=node1.stg.vpsfree.cz
image=/var/lib/confctl/carrier/netboot/http/$host/current/root.squashfs
unsquashfs -cat "$image" secrets/ssh_host_mldsa44_ed25519_key.pub | ssh-keygen -lf -
```

At [boot](../../cluster/cz.vpsfree/nodes/common/netboot.nix), the node
copies the keys from `/var/secrets` to `/etc/ssh` before sshd starts.
An older image may restore an earlier key or generate a temporary one.

## Install on a running node

Run `./tools/install-ssh-host-keys "$node"` on the build machine before
switching the node to a system that adds a host key type. This puts the
key in place before the new sshd service would generate one. Keep an
administrative session open. The installer needs noninteractive root SSH
access and at least one host key shared with the build machine.

The installer copies every generated pair to `/var/secrets` and `/etc/ssh`
over a verified connection. Private keys get mode `0600` and public keys
get mode `0644`. It replaces temporary keys found only in `/etc/ssh`.
A different identity in `/var/secrets` stops the install before any key
changes. Avoid `./tools/upload-node-secrets` during key changes. It writes
all secrets to `/var/secrets` and bypasses these checks.

The installer reports each key as `installed` or `unchanged`. It reloads
sshd when a configured key changes and verifies each configured identity
over a fresh SSH connection. A key marked `unused by current sshd` is
already on disk. This is normal on older nodes. Rerun the same command
after the switch to verify that sshd serves the new key.

If verification fails, use the open session to check the files and run
`sshd -t -f /etc/ssh/sshd_config`. If the files are correct but sshd still
serves the old key, run `sv hup sshd` and repeat the installer. Clients that
learned a temporary key may need to update that entry after confirming the
new fingerprint. Verify again after the next normal network boot.

## Rotate or retire keys

- To rotate a key, back up the current pair outside the image directory.
  For Ed25519, run `./tools/generate-node-secrets --recreate ed25519 "$node"`.
  Publish the checked images, then use
  `./tools/install-ssh-host-keys --replace "$node"` to authorize differences in
  stored identities. This flag covers every generated pair, including
  keys the current sshd leaves unused. Check for other differences first.
  For live rotation, change one type at a time
  to keep a trusted key for the next connection.
- To replace every configured SSH host key, back up all pairs outside
  the image directory and run
  `./tools/generate-node-secrets --recreate all "$node"`. This preserves
  retired keys and existing template values. If interrupted, repeat the
  full rotation before publishing to ensure every key changes. The installer
  can no longer authenticate a node serving only the old keys, even with
  `--replace`. Publish the verified images and boot the node from one of
  them. Check the new fingerprints against the build machine before
  updating clients.
- Retired keys remain in place by default. Once a type has left both
  nixpkgs defaults and the node's sshd configuration, move the retired
  pair out of the build secrets directory. Rebuild and confirm that the
  retired files are absent from the images before publishing. Then run
  `./tools/install-ssh-host-keys --prune "$node"` to remove obsolete
  `ssh_host_*_key` and `.pub` files from both node directories. Keep the
  backup for rollback.
