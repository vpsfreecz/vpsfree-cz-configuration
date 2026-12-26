#!/usr/bin/env bash
# Shared by the repository's node secret tools.
fail() { echo "$*" >&2; exit 1; }

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)

# Query once per invocation, even for a multi-node upload. Match exact
# machine names so a pattern can never rotate or upload multiple keys.
resolve_nodes() {
  local inventory machine name fqdn extra match target
  inventory=$(cd "$repo" && confctl ls -H -o name,host.fqdn \
    -a spin=vpsadminos -a netboot.enable=true 'cz.vpsfree/nodes/*')
  hosts=()
  for machine in "$@"; do
    match=
    while read -r name fqdn extra; do
      [[ $name == "$machine" && -n $name ]] || continue
      [[ -z $match && -z $extra && $fqdn =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]*$ ]] ||
        fail "Invalid or ambiguous node in confctl inventory: $machine"
      match=$fqdn
    done <<< "$inventory"
    [[ -n $match ]] || fail "Unknown netbooted vpsAdminOS node: $machine"
    # Distinct machine names must not address the same node.
    target=${match%.}
    while read -r name fqdn extra; do
      fqdn=${fqdn%.}
      [[ $name == "$machine" || ${fqdn,,} != "${target,,}" ]] ||
        fail "Ambiguous destination $match for $machine and $name"
    done <<< "$inventory"
    hosts+=("$match")
  done
}

load_node() {
  local specs
  resolve_nodes "$1"
  host=${hosts[0]}
  dir=/secrets/nodes/images/$host/secrets
  [[ ! -L ${dir%/*} && ! -L $dir ]] || fail "Unexpected symlink for $host"
  specs=$(cd "$repo" && nix eval --no-write-lock-file --raw .#lib.nodeHostKeySpecs)
  [[ -n $specs ]] || fail "No SSH host keys configured"
  mapfile -t host_keys <<< "$specs"
}

# OpenSSH refuses to read a group-readable private key as its owner.
# Compare the type and blob only, since comments may differ.
check_pair() {
  local file=$1 type=$2 public
  [[ -f $file && ! -L $file && ! -L $file.pub ]] || fail "Invalid host key $file"
  install -m 0600 "$file" "$tmp/key"
  ssh-keygen -y -P "" -f "$tmp/key" > "$tmp/public"
  public=$(cut -d' ' -f1,2 "$tmp/public")
  case "$type:${public%% *}" in
    "$type:ssh-$type"|ecdsa:ecdsa-sha2-*) ;;
    *) fail "Wrong key type in $file" ;;
  esac
  if [[ -e $file.pub ]]; then
    [[ -f $file.pub && $public == "$(cut -d' ' -f1,2 "$file.pub")" ]] ||
      fail "Public key does not match $file"
  fi
}
