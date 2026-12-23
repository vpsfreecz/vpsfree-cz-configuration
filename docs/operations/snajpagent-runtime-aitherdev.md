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
