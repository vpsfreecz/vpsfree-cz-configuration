# snajpagent runtime on Aitherdev

The Aitherdev configuration records the registry, user profile and authority
directory for `vpsfree-cz`. Leave the snajpagent runtime disabled until the host
and user profile select matching packages. Set the `devWorkspace` role in the
`dev-workspace` channel and the workspace’s nested
`vpsfree-dev-workspace/dev-workspace` input to the same reviewed runtime
revision. The system configuration provides host support. The workspace owner
selects the application through the user profile.

Use the configuration shell to select the reviewed host runtime after approval.

```sh
confctl inputs channel set --commit dev-workspace devWorkspace REVISION
```

Compare the effective host module and workspace application inputs before the
first switch. The workspace pins the reviewed native snajpagent revision
separately. The application must qualify that exact native output before the
portal can use the managed-session contract.

Keep gateway turns and the separate Team, Fork, attachment, goal, plan and
provider permissions off for the first switch. If the first-use record and the
selected package disagree about the storage format, keep both for recovery.
Do not retry creation.

For writer exclusion, first use and verification after an interrupted attempt,
see `docs/snajpagent-runtime-host.md` in the
[dev-workspace source](https://github.com/aither64/dev-workspace) at the revision
selected by the `devWorkspace` role. Reserve the machine and use the normal
configuration and user-profile switch procedures at their respective approval
gates.
