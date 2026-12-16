# Workspace portal logins on aitherdev

Every login gives full control of the same workspace, including sensitive
sessions. Only grant access to people you trust to act as the workspace owner.
The portal's network restrictions still apply.

nginx checks the owner's login against the file managed by the host module.
It checks other names against `/var/lib/dev-workspaces/auth/htpasswd.operators`.
Before the first deployment, check for an existing operators file. Review any
entries before enabling them. If the file is absent, the system creates it empty.

## Grant or rotate access

Run these commands as root on aitherdev after deployment. Replace `LOGIN` with
the operator's username. Choose a unique name distinct from the owner.
Check that the file belongs to `root:nginx` with mode `640` before editing it.

```sh
nix-shell -p apacheHttpd
file=/var/lib/dev-workspaces/auth/htpasswd.operators
stat -c '%U:%G %a' "$file"
```

Use a password manager to generate 64 random hexadecimal characters and enter
them at the prompts. The low bcrypt cost assumes a random password of this
strength. Omit `-c` to preserve other logins.

```sh
htpasswd -B -C 5 "$file" LOGIN
```

Share the password through a private channel.
Verify that both the owner and the new operator can open the portal.

## Revoke access

In the same shell, run `htpasswd -D "$file" LOGIN`. Check that a fresh request
with the old login gets HTTP 401 and the owner can still sign in. nginx reads
the file on each request. An open stream can continue until it closes.
Review any other credentials the operator had access to.

Rolling back to an owner-only configuration disables additional logins but
leaves the file on disk. Remove revoked entries before deploying a configuration
that reads it again.
