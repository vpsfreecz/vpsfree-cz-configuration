set -euo pipefail

reject() {
  if "$@"; then
    echo "Expected failure from $*" >&2
    exit 1
  fi
}

# Read a fresh inventory on every invocation, using the flake's real key types.
confctl() {
  [[ $* == 'ls -H -o name,host.fqdn -a spin=vpsadminos -a netboot.enable=true cz.vpsfree/nodes/*' ]] ||
    return 1
  cat inventory
  [[ ! -e lookup-failed ]]
}
nix() {
  [[ $* == 'eval --no-write-lock-file --raw .#lib.nodeHostKeySpecs' ]] || return 1
  echo "$NODE_HOST_KEY_SPECS"
}
rsync() { echo "$*" >> transfers; }
export -f confctl nix rsync

machine=cz.vpsfree/nodes/stg/node1
host=node.example
hybrid=ssh_host_mldsa44_ed25519_key
ed=ssh_host_ed25519_key
rsa=ssh_host_rsa_key
dir=$PWD/build/images/$host/secrets
etc=$PWD/node/etc/ssh
var=$PWD/node/var/secrets
mkdir -p build/template "$etc" "$var"
echo shared > build/template/other
echo "$machine   $host" > inventory
reject ./tools/generate-node-secrets ../bad
reject ./tools/generate-node-secrets "$host"
reject ./tools/generate-node-secrets 'cz.vpsfree/nodes/stg/*'
reject ./tools/install-ssh-host-keys 'cz.vpsfree/machines/build#stg/node1'
touch lookup-failed
reject ./tools/generate-node-secrets "$machine"
unlink lookup-failed
echo "$machine duplicate.example" >> inventory
reject ./tools/generate-node-secrets "$machine"
echo "$machine $host" > inventory
echo "cz.vpsfree/nodes/stg/other $host" >> inventory
reject ./tools/generate-node-secrets --recreate all "$machine"
reject ./tools/upload-node-secrets "$machine"
test ! -e transfers
echo "$machine ../bad" > inventory
reject ./tools/generate-node-secrets "$machine"
test ! -e build/images
echo "$machine   $host" > inventory
touch "build/template/$ed"
reject ./tools/generate-node-secrets "$machine"
unlink "build/template/$ed"
./tools/generate-node-secrets "$machine"
cmp build/template/other "$dir/other"
for name in "$rsa" "$ed" "$hybrid"; do
  test "$(stat -c %a "$dir/$name")" = 640
  test "$(stat -c %a "$dir/$name.pub")" = 644
  install -m 0600 "$dir/$name" key
  ssh-keygen -y -f key | cmp -s - "$dir/$name.pub"
done

# Complement a pre-upgrade node, including missing template entries.
mv "$dir/$hybrid" "$dir/$hybrid.pub" .
echo customized > "$dir/other"
mkdir build/template/nested
echo added > build/template/nested/new
chmod 0640 build/template/nested/new
cp -r "$dir" original
./tools/generate-node-secrets "$machine"
for file in original/*; do cmp -s "$file" "$dir/${file##*/}"; done
cmp build/template/nested/new "$dir/nested/new"
test "$(stat -c %a "$dir/nested/new")" = 640
test "$(stat -c %a "$dir")" = 750
if cmp -s "$hybrid.pub" "$dir/$hybrid.pub"; then exit 1; fi
cp -r "$dir" backfilled
./tools/generate-node-secrets "$machine"
diff -qr backfilled "$dir"
mv "$dir/$ed.pub" saved.pub
./tools/generate-node-secrets "$machine"
diff -qr backfilled "$dir"
test "$(stat -c %a "$dir/$ed.pub")" = 644
mv "$dir/$ed" saved.private
reject ./tools/generate-node-secrets "$machine"
test ! -e "$dir/$ed"
mv saved.private "$dir/$ed"
reject ./tools/generate-node-secrets --recreate unknown "$machine"
diff -qr backfilled "$dir"

# Model strict SSH host verification for each algorithm and run the remote
# shell locally. OpenSSH validates the real key pairs and sshd config.
ssh() {
  local known arg algorithm name
  for arg in "$@"; do
    case $arg in
      UserKnownHostsFile=*) known=${arg#*=} ;;
      HostKeyAlgorithms=*) algorithm=${arg#*=} ;;
    esac
  done
  [[ $* == *StrictHostKeyChecking=yes* && $* == *"root@$host"* ]] || return 1
  case $algorithm in
    ssh-ed25519) name=$ed ;;
    ssh-mldsa44-ed25519) name=$hybrid ;;
    rsa-sha2-512) name=$rsa ;;
    *) return 1 ;;
  esac
  [[ -f served/$name.pub ]] || return 1
  grep -Fxq "$host $(cut -d' ' -f1,2 "served/$name.pub")" "$known" || return 1
  echo "$algorithm" >> connections
  if [[ ${!#} != true ]]; then
    if [[ -e old-node ]]; then
      # Only the node lacks support for the new format.
      # shellcheck disable=SC2329 # The remote shell calls this exported function.
      ssh-keygen() {
        if cmp -s "${!#}" "$dir/$hybrid"; then return 1; fi
        command ssh-keygen "$@"
      }
      export dir
      export -f ssh-keygen
    fi
    bash -c "${!#}"
  fi
}
sv() {
  [[ $* == "hup sshd" && ! -e block-reload ]] || return 1
  cp "$etc"/ssh_host_*_key.pub served/
  echo reload >> reloads
}
export -f ssh sv
export host etc ed hybrid rsa
for name in "$ed" "$rsa"; do
  for dest in "$etc" "$var"; do
    install -m 0600 "original/$name" "$dest/"
    cp "original/$name.pub" "$dest/"
  done
  echo "HostKey $etc/$name" >> "$etc/sshd_config"
done
mkdir served
cp "$etc"/ssh_host_*_key.pub served/
cp "$hybrid.pub" "$dir/"
reject ./tools/generate-node-secrets "$machine"
reject ./tools/install-ssh-host-keys "$machine"
cp "backfilled/$hybrid.pub" "$dir/"

expect_status() {
  local row
  printf -v row '%-24s  %-28s  %-9s  %s' "$host" "$1" "$2" "$3"
  grep -Fx "$row" report
}

# Stage the new key before the node upgrade, without reloading sshd or
# trying to connect with a key the running daemon does not serve.
touch old-node
./tools/install-ssh-host-keys "$machine" > report
expect_status "$hybrid" installed "unused by current sshd"
for name in "$ed" "$rsa"; do
  expect_status "$name" unchanged verified
done
for dest in "$etc" "$var"; do
  cmp -s "$dir/$hybrid" "$dest/$hybrid"
  cmp -s "$dir/$hybrid.pub" "$dest/$hybrid.pub"
  test "$(stat -c %a "$dest/$hybrid")" = 600
  test "$(stat -c %a "$dest/$hybrid.pub")" = 644
done
./tools/install-ssh-host-keys "$machine" > report
expect_status "$hybrid" unchanged "unused by current sshd"
test ! -e reloads
install -m 0600 "$hybrid" "$var/$hybrid"
reject ./tools/install-ssh-host-keys "$machine"
cmp -s "$hybrid" "$var/$hybrid"
./tools/install-ssh-host-keys --replace "$machine"
cmp -s "$dir/$hybrid" "$var/$hybrid"
test ! -e reloads

# After activation the same files must pass live verification.
unlink old-node
echo "HostKey $etc/$hybrid" >> "$etc/sshd_config"
cp "$etc/$hybrid.pub" served/
./tools/install-ssh-host-keys "$machine" > report
expect_status "$hybrid" unchanged verified

# A node upgraded without staging generated a temporary key instead.
# A HostKey alias must still trigger a reload and live verification.
cp "$etc/sshd_config" config
ln -s "$hybrid" "$etc/hybrid-alias"
sed -i "s|/$hybrid$|/hybrid-alias|" "$etc/sshd_config"
unlink "$var/$hybrid"
unlink "$var/$hybrid.pub"
install -m 0600 "$hybrid" "$etc/"
cp "$hybrid.pub" "$etc/"
cp "$hybrid.pub" served/
mkdir untrusted
mv "served/$ed.pub" "served/$rsa.pub" untrusted/
reject ./tools/install-ssh-host-keys --replace "$machine"
test ! -e reloads
mv untrusted/* served/

# Interrupt the first write to /var/secrets. A plain retry must work.
# shellcheck disable=SC2329 # The remote shell calls this exported function.
install() {
  if [[ ${!#} == "$var/"* ]]; then
    echo partial > "${!#}"
    touch interrupted
    return 1
  fi
  command install "$@"
}
export -f install
export var
reject ./tools/install-ssh-host-keys "$machine"
unset -f install
test -e interrupted
test ! -e "$var/$hybrid"
cmp -s "$hybrid" "$etc/$hybrid"
test ! -e reloads
./tools/install-ssh-host-keys "$machine" > report
expect_status "$hybrid" installed verified
test "$(wc -l < reloads)" = 1
tail -3 connections | sort | cmp -s - <(printf '%s\n' rsa-sha2-512 ssh-ed25519 ssh-mldsa44-ed25519)
cp config "$etc/sshd_config"
unlink "$etc/hybrid-alias"
./tools/install-ssh-host-keys "$machine"
test "$(wc -l < reloads)" = 1

# A node-specific rotation needs --replace. A late conflict must leave even
# earlier, missing keys untouched. The other trusted identities still work.
./tools/generate-node-secrets --recreate ed25519 "$machine"
if cmp -s "$dir/$ed" "original/$ed"; then exit 1; fi
cmp -s "$dir/$rsa" "original/$rsa"
cmp -s "$dir/$hybrid" "backfilled/$hybrid"
unlink "$var/$rsa"
reject ./tools/install-ssh-host-keys "$machine"
test ! -e "$var/$rsa"
cmp -s "$var/$ed" "original/$ed"
# Files can be current while sshd still serves an old identity. Verify
# that the installer detects this until the operator reloads sshd.
touch block-reload
reject ./tools/install-ssh-host-keys --replace "$machine"
cmp -s "$dir/$ed" "$etc/$ed"
reject ./tools/install-ssh-host-keys "$machine" > report
expect_status "$ed" unchanged "verification failed"
expect_status "$hybrid" unchanged verified
unlink block-reload
sv hup sshd
./tools/install-ssh-host-keys "$machine"
test "$(wc -l < reloads)" = 2

# Pruning is explicit, never affects configured keys or unrelated files.
old=ssh_host_ecdsa_key
ssh-keygen -q -t ecdsa -N "" -f "$etc/$old"
cp "$etc/$old" "$etc/$old.pub" "$var/"
for dest in "$var" "$etc"; do
  touch "$dest/ssh_host_notes" "$dest/$old-cert.pub"
done
./tools/install-ssh-host-keys "$machine"
test -e "$etc/$old"
cp "$etc/$old.pub" "$dir/"
reject ./tools/install-ssh-host-keys --prune "$machine"
unlink "$dir/$old.pub"
cp "$etc/sshd_config" config
echo "HostKey $etc/$old" >> "$etc/sshd_config"
reject ./tools/install-ssh-host-keys --prune "$machine"
test -e "$var/$old"
cp config "$etc/sshd_config"
ln -s "$old" "$etc/alias"
echo "HostKey $etc/alias" >> "$etc/sshd_config"
reject ./tools/install-ssh-host-keys --prune "$machine"
test -f "$etc/alias"
test -e "$var/$old.pub"
cp config "$etc/sshd_config"
unlink "$etc/alias"
./tools/install-ssh-host-keys --prune "$machine"
for dest in "$etc" "$var"; do
  test ! -e "$dest/$old"
  test ! -e "$dest/$old.pub"
  test -e "$dest/ssh_host_notes"
  test -e "$dest/$old-cert.pub"
  test ! -e "$dest/other"
done

# Boot from the build copy using the actual netboot hook.
mkdir -p boot/etc/ssh boot/var
cp -rp "$dir" boot/var/secrets
bash -e post-boot
for dest in "$etc" "$var" boot/etc/ssh; do
  for name in "$rsa" "$ed" "$hybrid"; do
    cmp -s "$dir/$name" "$dest/$name"
    cmp -s "$dir/$name.pub" "$dest/$name.pub"
    test "$(stat -c %a "$dest/$name")" = 600
    test "$(stat -c %a "$dest/$name.pub")" = 644
  done
done

# A conflict on the last type must leave all earlier pairs intact.
ssh-keygen -q -t ecdsa -N "" -f "$dir/$old"
cp -r "$dir" before-all
mv "$dir/$hybrid" saved-hybrid
mkdir "$dir/$hybrid"
reject ./tools/generate-node-secrets --recreate all "$machine"
rmdir "$dir/$hybrid"
mv saved-hybrid "$dir/$hybrid"
diff -qr before-all "$dir"

# Full rotation leaves no shared identity with the running node.
./tools/generate-node-secrets --recreate all "$machine"
for name in "$rsa" "$ed" "$hybrid"; do
  if cmp -s "before-all/$name.pub" "$dir/$name.pub"; then exit 1; fi
  install -m 0600 "$dir/$name" key
  ssh-keygen -y -f key | cmp -s - "$dir/$name.pub"
done
for file in "$old" "$old.pub" other nested/new; do
  cmp -s "before-all/$file" "$dir/$file"
done
cp -r "$dir" rotated
./tools/generate-node-secrets "$machine"
diff -qr rotated "$dir"
reject ./tools/install-ssh-host-keys --replace "$machine"

# Bulk upload resolves all names before the first transfer. A new node
# becomes usable immediately in the same shell.
second=cz.vpsfree/nodes/stg/node2
reject ./tools/upload-node-secrets "$machine" "$second"
test ! -e transfers
echo "$second second.example" >> inventory
./tools/generate-node-secrets "$second"
test -f "build/images/second.example/secrets/$hybrid"
./tools/upload-node-secrets "$machine" "$second"
cmp -s transfers - <<EOF
-rltgoDv $dir/ $host:/var/secrets/
-rltgoDv $PWD/build/images/second.example/secrets/ second.example:/var/secrets/
EOF
reject ./tools/update-node-secrets "$machine"
echo updated > build/template/other
./tools/update-node-secrets
cmp build/template/other "$dir/other"
cmp build/template/other build/images/second.example/secrets/other
