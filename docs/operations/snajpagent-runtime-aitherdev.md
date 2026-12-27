# snajpagent runtime on Aitherdev

The Aitherdev configuration enables managed New for `vpsfree-cz` and records
its registry, user profile and authority directory. The Direct and paired-file
declarations are separate from New. The paired Fork declaration permits the
exact retained destination it names. Set the `devWorkspace` role in the
`dev-workspace` channel and the workspace’s nested
`vpsfree-dev-workspace/dev-workspace` input to the same reviewed runtime
revision. The system configuration provides host support. The workspace owner
selects the application through the user profile.

Use the configuration shell to select the reviewed host runtime after approval.

```sh
confctl inputs channel set --commit dev-workspace devWorkspace REVISION
```

Before switching, compare the inputs for the host module and the workspace
application. The generic pins select matching versions of the host module and
the default workspace package. Managed New selects its writer and reader
packages separately. Verify the selected writer, its own reader and the passive
readers before changing the serving profile.

Check the installed New declaration, host helper, sudo rule, supervisor unit
and paired declarations against the candidate. A system switch can replace the
watched New file even when its contents match. Resolve that continuity issue
before switching a host with active teams. Preserve the scheduled archive
guard in the user service. If the first-use record and selected package
disagree about the storage format, keep both for recovery and leave the
creation attempt in place.

For writer exclusion, first use and verification after an interrupted attempt,
see `docs/snajpagent-runtime-host.md` in the
[dev-workspace source](https://github.com/aither64/dev-workspace) at the revision
selected by the `devWorkspace` role. Reserve the machine and use the normal
configuration and user-profile switch procedures at their respective approval
gates.

## Model choices for new workers

Prepend a new entry to the list in
`cluster/cz.vpsfree/machines/aitherdev/snajpagent-models.nix`. Only
the first entry supplies choices for new workers. Leave prior entries in
place for running sessions and their recovery. Compare each
provider's visible
models and reasoning efforts with its catalog. The gateway also handles
private IRC replies for subscription teams. The initial gateway effort must
work on the original-effort fallback model. The primary can use additional
efforts in Settings after launch.

Install the generated `/etc/dev-workspaces/snajpagent-models.json`
alongside the original declarations. It changes only the model and effort
lists. Keep the original declarations for existing launches, and retain
the current lists while their sessions need them for recovery. Check New
and the settings of a retained worker after reconnecting the portal.

## Direct Daybreak roles

Keep `snajpagent-direct.json` byte for byte. Existing workers use the
digest of the entire launch menu for Send, Resume and Revive. Aitherdev
installs the expanded menu separately in
`/etc/dev-workspaces/snajpagent-direct-roles-v1.json`. Only requests with
a saved role mapping use the expanded menu to render the launch settings.

Supervisors started with both files check both declarations for Direct
operations, including Standard team starts and Resume. Keep both files
unchanged while any of these supervisors, recovery operations, mapped
sessions or reservations remain. Removing either file early can hold
unrelated Direct operations. To withdraw a preset, change the offer and
keep the menus. Use a new versioned declaration for future additions.
Before a host switch compare each installed file with the candidate using
`cmp`. On the first deployment only the original file exists.

1. Compare the candidate New and Direct declarations with the installed
   files. Protect active rooms against replacement of watched files.
   Install the additional declaration before enabling the role preset.
   Older readers ignore the new file.
2. Build the matching primary and viewer. Verify the writer, readers,
   CLI, retained owners and readiness records under the serving locks.
   Run the candidate's paired inventory check with the original profile.
3. Reconnect the portal to load both menus. Check the socket peer and
   the registered route. Verify both Daybreak roles and efforts on New,
   then verify access to existing Direct sessions and their original
   launch settings.

If activation fails before the new writer accepts work, restore the previous
selection under the same locks after proving it has no new owners or requests.
Otherwise keep the compatible reader, writer and menus and recover forward.
The runtime's paired serving procedure describes the readiness checks.

### Verify paired Start

Use the primary package declared by the running viewer for Snajpagent
Start. The profile and the stable CLI link can still point to older
helpers. From the registered workspace, check the selected command
without creating a session.

```sh
unit=workspace-portal@vpsfree-cz.service
pid=$(systemctl --user show "$unit" -p MainPID --value)
viewer=$(dirname "$(dirname "$(readlink -e "/proc/$pid/exe")")")
primary=$(jq -er .primaryPackage "$viewer/share/dev-workspace/portal-serving.json")
cmp "$primary/share/dev-workspace/daybreak-starting-preset.json" \
  "$viewer/share/dev-workspace/daybreak-starting-preset.json"
"$primary/bin/dev-session" --workspace vpsfree-cz start --backend snajpagent --help
```

For a new Daybreak session use that command with the session name,
`--provider openai --daybreak` and the desired team in place of `--help`.
Check that the primary has schema 3 and the expected Snajpagent mapping.
The Codex Daybreak command continues to use the viewer.

## Updating a team after a failed first turn

The update target in `dev-workspace-site.nix` uses a repaired native
writer. It can restore a team whose first request failed before it
produced a public chat entry. The primary still starts new sessions.
Older workers use `updatePackage` in the viewer declaration to find
their CLI. Check the actual update destination with the running viewer
identified above.

```sh
readlink "$viewer/share/dev-workspace/snajpagent-update-target"
```

Compare that path with the configured target and the update helper’s
policy. Before changing the target, run the packaged team update check
against every configured source. Keep the existing viewer and helper
available until the new pair passes its checks.

The append procedure in the runtime guide covers predecessors that
share the primary’s native writer. This repaired target has a different
writer. To make it a source for another update, first qualify its
executable and CLI as a retained pair in the next viewer and supervisor.
After a team adopts the repair, keep a viewer that supports it. If the
update stops midway, resume the saved operation with that viewer.
