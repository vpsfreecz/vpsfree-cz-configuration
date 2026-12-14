# Porting the cluster configuration to a new NixOS release

Read both the [NixOS release notes](https://nixos.org/manual/nixos/stable/release-notes)
and the [Nixpkgs release notes](https://nixos.org/manual/nixpkgs/stable/release-notes)
for the target release. For changes owned upstream, follow the
[vpsAdminOS porting guide](https://github.com/vpsfreecz/vpsadminos/blob/staging/PORTING.md)
or the [vpsAdmin porting guide](https://github.com/vpsfreecz/vpsadmin/blob/master/PORTING.md).

## Identify the affected inputs and machines

From the repository root, enter the pinned shell with `nix develop`. Use
`confctl inputs channel ls` to see which root inputs each channel supplies.
In `flake.nix`, trace those inputs and their `follows` edges. Check the
root node's `inputs` in `flake.lock` to find the corresponding locked
revisions.

| Channel | Role | Root input |
| --- | --- | --- |
| `nixos-stable` | `nixpkgs` | `nixpkgsStable` |
| `os-staging` | `vpsadminos` | `vpsadminosOsStaging` |
| `vpsadmin` | `vpsadmin` | `vpsadminServices` |

The Prague proxy uses these three channels. Both its OS input and its vpsAdmin
provider follow `nixpkgsStable`. The provider's own `vpsadminos` follows
`vpsadminosStaging`, which uses `nixpkgsStaging`. The separate `staging` and
`production` channels have their own Nixpkgs, OS and provider inputs. Read
the release branch for each Nixpkgs input from its declaration in `flake.nix`.
Include consumers reached through nested follows and shared modules when
checking the scope of a port.

Read each affected machine's `inputs.channels` and `inputs.overrides`. Later
channels win for a shared role, and machine overrides take precedence. Check
the exact selection with `confctl ls`. For example, use the proxy for a
change that affects its channels and the staging node for a change that
affects that node's channel.

```sh
confctl ls 'cz.vpsfree/containers/prg/proxy'
confctl ls 'cz.vpsfree/nodes/stg/node1'
```

For a carried system, use the full name printed by Confctl, including any
`#` suffix. Keep the selector quoted.

## Update the intended input

For a refresh on the current release branch, update one channel role. For
example, to refresh stable Nixpkgs:

```sh
confctl inputs channel update --commit --no-changelog nixos-stable nixpkgs
```

To switch the stable channel to a new release, identify its root input in the
channel listing before editing `flake.nix`. Change `nixpkgsStable.url` to the
target release branch, then regenerate its lock with the root input command.
The channel command evaluates the old lock before updating, which fails once
the URL has changed.

```sh
confctl inputs update nixpkgsStable
git diff -- flake.nix flake.lock
```

Use the declared root input name even if the lock uses a different internal
node name. Review the intended revision and any transitive lock changes.
Commit the release declaration and its generated lock together, separately
from local port fixes.

## Port and verify the affected systems

Review the enabled configurations under `cluster/` and the modules, profiles,
service fragments, packages and overlays they import. Migrate deprecated or
renamed options, check which changed defaults need an explicit setting, and
verify package and service configuration changes against the target release.
Keep `system.stateVersion` unless the affected state has a separate migration
plan.

For each affected machine, evaluate its system and automatic rollback with the
candidate's actual pins, follows and machine overrides. During a Nixpkgs port,
require these evaluations to pass with `abort-on-warn` before building. Disable
the eval cache so that a previous result cannot hide a warning. For example,
when the Prague proxy is affected, run the following from the repository root.

```sh
(
  machine='cz.vpsfree/containers/prg/proxy'
  key="$(nix eval --impure --raw ".#confctl.machineKeys.\"$machine\"")" || exit $?
  nix eval --impure --json ".#confctl.inputsInfo.$key" || exit $?
  nix eval --impure --json --option abort-on-warn true --option eval-cache false \
    --show-trace ".#confctl.build.$key" --apply \
    'outputs: {
      toplevel = outputs.toplevel.drvPath;
      autoRollback = outputs.autoRollback.drvPath;
    }'
)
```

If evaluation fails, follow the trace to the option or package caller that
uses the deprecated interface. Fix it in the owning configuration or provider,
update the appropriate input if needed, and rerun the check on the final
composed inputs. When the evaluations pass, build the selected machine normally.

```sh
confctl build 'cz.vpsfree/containers/prg/proxy'
```

Run relevant existing flake checks too. For a change to the proxy's
Prometheus query access, run
`nix build --no-link '.#checks.x86_64-linux.prometheus-query-access'`.
Read the build logs even when the commands exit successfully. Fix port-related
build warnings and rerun the affected evaluations, builds and checks.

When a build leaves service behavior untested, check the candidate's rendered
configuration with the packaged daemon's parser and exercise startup in a
disposable environment where practical. The [mx2 runbook](mx2.md) shows how
an isolated service check complements a build of the actual container.

## Prepare rollout and recovery

Before an authorized rollout, keep a usable previous generation and check
whether the new service can change persisted state in a way that prevents
rollback. Choose an order that preserves dependencies and verify service
health after activation. Where applicable, use the
[service runbooks](README.md) and the
[vpsAdmin livepatch history rollout and rollback procedure](vpsadmin-livepatch-history-deployment.md).
Confctl's `deploy … dry-activate` can build, copy and run a dry activation on
the target. Treat it as part of the rollout, with separate authorization.
