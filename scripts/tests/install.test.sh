#!/usr/bin/env bash
# Tests install.sh with fake kubectl, helm, curl, k3s and system tools on PATH. No network, no root, no cluster.
# shellcheck disable=SC2016  # the fake commands are deliberately single-quoted scripts

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/etc"
pass=0 fail=0
ok() { echo "  ok   $1"; pass=$((pass + 1)); }
bad() { echo "  FAIL $1"; fail=$((fail + 1)); }

fake() { # name, body
	printf '#!/bin/sh\n%s\n' "$2" >"$TMP/bin/$1"
	chmod +x "$TMP/bin/$1"
}
fake id 'if [ "$1" = "-u" ]; then echo "${FAKE_UID:-0}"; fi'
fake uname 'case "$1" in -m) echo "${FAKE_ARCH:-x86_64}";; *) echo Linux;; esac'
fake nproc 'echo "${FAKE_CPUS:-8}"'
fake df 'printf "Filesystem 1024-blocks Used Available Capacity Mounted\n/dev/x 1 1 %s 1%% /\n" "${FAKE_DISK_KB:-209715200}"'
fake ss 'printf "State Recv-Q Send-Q Local Peer\n"; for p in $FAKE_BUSY_PORTS; do printf "LISTEN 0 0 0.0.0.0:%s 0.0.0.0:*\n" "$p"; done'
fake systemctl 'exit 0'
fake sleep 'exit 0'
fake curl '
case "$*" in
*ghcr.io/token*) printf %s "${FAKE_CHART_CODE:-200}"; exit 0;;
*-w*) [ -n "${FAKE_NO_NET:-}" ] && { printf 000; exit 6; }; printf 401; exit 0;;
*get.k3s.io*) echo "echo k3s-installed >>\"$FAKE_LOG\"; touch \"$FAKE_UP\""; exit 0;;
*) exit 22;;
esac'
fake kubectl '
echo "kubectl $*" >>"$FAKE_LOG"
case "$*" in
*cluster-info*) [ -n "${FAKE_CLUSTER:-}" ] || [ -f "$FAKE_UP" ] || exit 1;;
*nodeInfo*) printf %s "${FAKE_KVER:-v1.31.2+k3s1}";;
*"get nodes -o"*) printf 10.0.0.5;;
*"get nodes"*) [ -f "$FAKE_UP" ] || [ -n "${FAKE_CLUSTER:-}" ] || exit 1;;
*"get secret"*"api-key"*) printf %s "${FAKE_API_B64:-}";;
*"get secret"*"internal-service-token"*) printf %s "${FAKE_TOK_B64:-}";;
*"get svc zynera-ui"*) printf 31234;;
*"apply -f -"*) cat >/dev/null;;
*"current-context"*) echo test-ctx;;
*"get pods"*) echo "x 0/1 ImagePullBackOff 0 1m";;
*rollout*) [ -n "${FAKE_ROLLOUT_FAIL:-}" ] && exit 1; exit 0;;
esac
exit 0'
fake helm '
echo "helm $*" >>"$FAKE_LOG"
case "$1" in
status) [ -n "${FAKE_RELEASE:-}" ];;
show) [ -z "${FAKE_NO_CHART:-}" ];;
upgrade) [ -n "${FAKE_HELM_FAIL:-}" ] && exit 1; for a in "$@"; do last="$a"; done; exit 0;;
esac'
fake k3s-uninstall.sh 'echo k3s-uninstalled >>"$FAKE_LOG"'
printf 'ID=ubuntu\nPRETTY_NAME="Ubuntu 24.04 LTS"\n' >"$TMP/etc/os-release"
printf 'ID=centos\nPRETTY_NAME="CentOS"\n' >"$TMP/etc/os-release-centos"
printf 'MemTotal:       32000000 kB\n' >"$TMP/etc/meminfo"
printf 'MemTotal:        4000000 kB\n' >"$TMP/etc/meminfo-low"

export FAKE_LOG="$TMP/log" FAKE_UP="$TMP/cluster-up" FAKE_BUSY_PORTS=""
SYSPATH="/usr/bin:/bin"

run() { # extra env assignments are exported by the caller; args go to install.sh
	: >"$FAKE_LOG"
	env PATH="$TMP/bin:$SYSPATH" \
		ZYNERA_LOG="$TMP/install.log" ZYNERA_STATE_DIR="$TMP/state" ZYNERA_BIN_DIR="$TMP/bin" \
		ZYNERA_OS_RELEASE="${ZYNERA_OS_RELEASE:-$TMP/etc/os-release}" ZYNERA_MEMINFO="${ZYNERA_MEMINFO:-$TMP/etc/meminfo}" ZYNERA_DISK_PATH="$TMP" \
		ZYNERA_K3S_KUBECONFIG="$TMP/none.yaml" ZYNERA_HELM_VERSION=v0 \
		sh "$ROOT/install.sh" "$@" >"$TMP/out" 2>&1
}
logged() { grep -qF -- "$1" "$FAKE_LOG"; }
said() { grep -qF -- "$1" "$TMP/out"; }
reset() { rm -rf "$TMP/state" "$FAKE_UP"; unset FAKE_KVER FAKE_CLUSTER FAKE_NO_NET FAKE_UID FAKE_CPUS FAKE_DISK_KB FAKE_API_B64 FAKE_TOK_B64 FAKE_HELM_FAIL FAKE_NO_CHART FAKE_CHART_CODE FAKE_RELEASE FAKE_ARCH FAKE_ROLLOUT_FAIL || true; export FAKE_BUSY_PORTS=""; }

# 1. flags
reset
rc=0; run --bogus || rc=$?
if [ "$rc" -eq 2 ] && said "Unknown option"; then ok "unknown flag exits 2 with a message"; else bad "unknown flag ($rc)"; fi
rc=0; run --help || rc=$?
if [ "$rc" -eq 0 ] && said "--uninstall" && said "--check"; then ok "--help lists the modes"; else bad "--help"; fi
rc=0; run --namespace 'Bad_NS' --check || rc=$?
if [ "$rc" -eq 2 ]; then ok "invalid namespace is rejected"; else bad "invalid namespace ($rc)"; fi
rc=0; run --version || rc=$?
if [ "$rc" -eq 2 ]; then ok "--version without a value is rejected"; else bad "--version missing value ($rc)"; fi

# 2. --check passes on a healthy box and changes nothing
reset; export FAKE_CLUSTER=1
rc=0; FAKE_UID=1000 run --check || rc=$?
if [ "$rc" -eq 0 ] && said "All checks passed" && ! logged "helm upgrade" && [ ! -d "$TMP/state" ]; then ok "--check on a healthy machine passes, as non-root, changes nothing"; else bad "--check healthy ($rc)"; cat "$TMP/out"; fi

# 3. preflight failures name the fix
reset; export FAKE_CLUSTER=1
rc=0; FAKE_KVER=v1.28.4 run --check || rc=$?
if [ "$rc" -eq 1 ] && said "needs 1.30 or newer"; then ok "an old existing cluster (below 1.30) stops with a fix"; else bad "k8s version ($rc)"; fi
rc=0; ZYNERA_MEMINFO="$TMP/etc/meminfo-low" run --check || rc=$?
if [ "$rc" -eq 1 ] && said "Only 3 GB of memory" && said "Fix:"; then ok "low memory stops with a plain-English fix"; else bad "low memory ($rc)"; cat "$TMP/out"; fi
rc=0; FAKE_CPUS=1 run --check || rc=$?
if [ "$rc" -eq 1 ] && said "Only 1 CPU"; then ok "too few CPUs stops"; else bad "cpus ($rc)"; fi
rc=0; FAKE_DISK_KB=1048576 run --check || rc=$?
if [ "$rc" -eq 1 ] && said "free disk space"; then ok "too little disk stops"; else bad "disk ($rc)"; fi
rc=0; FAKE_NO_NET=1 run --check || rc=$?
if [ "$rc" -eq 1 ] && said "Cannot reach ghcr.io"; then ok "no internet stops and names ghcr.io"; else bad "net ($rc)"; fi
rc=0; FAKE_ARCH=aarch64 run --check || rc=$?
if [ "$rc" -eq 1 ] && said "x86_64"; then ok "unsupported architecture stops"; else bad "arch ($rc)"; fi
reset
rc=0; FAKE_BUSY_PORTS="6443" run --check || rc=$?
if [ "$rc" -eq 1 ] && said "Port 6443 is already used"; then ok "busy cluster port stops when no cluster exists"; else bad "ports ($rc)"; cat "$TMP/out"; fi
rc=0; ZYNERA_OS_RELEASE="$TMP/etc/os-release-centos" run --check || rc=$?
if [ "$rc" -eq 1 ] && said "Ubuntu or Debian"; then ok "unsupported OS stops when a cluster must be installed"; else bad "os ($rc)"; fi
export FAKE_CLUSTER=1
rc=0; ZYNERA_MEMINFO="$TMP/etc/meminfo-low" run --force || rc=$?
if said "Continuing anyway" && logged "helm upgrade"; then ok "--force continues past a failed check"; else bad "--force"; fi

# 4. install requires root
reset; export FAKE_CLUSTER=1
rc=0; FAKE_UID=1000 run || rc=$?
if [ "$rc" -eq 1 ] && said "administrator rights" && ! logged "helm upgrade"; then ok "install refuses to run without root"; else bad "non-root install ($rc)"; fi

# 5. install on an existing cluster
reset; export FAKE_CLUSTER=1
rc=0; run --set ollama.defaultModel=qwen2.5:3b || rc=$?
if [ "$rc" -eq 0 ] && logged "helm upgrade --install zynera oci://ghcr.io/zyvorai/charts/zynera-core --version 1.0.1 --namespace zynera -f $TMP/state/values.yaml --set ollama.defaultModel=qwen2.5:3b --wait"; then ok "helm gets the OCI chart, version, values file, extra --set and --wait"; else bad "helm args"; cat "$FAKE_LOG"; fi
if ! logged "k3s-installed"; then ok "existing cluster: k3s is not installed"; else bad "k3s installed on existing cluster"; fi
if [ "$(stat -c %a "$TMP/state/credentials" 2>/dev/null || stat -f %Lp "$TMP/state/credentials")" = 600 ] &&
	[ "$(stat -c %a "$TMP/state/values.yaml" 2>/dev/null || stat -f %Lp "$TMP/state/values.yaml")" = 600 ]; then ok "credentials and values files are mode 600"; else bad "file modes"; fi
key=$(sed -n 's/^access key: //p' "$TMP/state/credentials")
if [ "${#key}" -eq 32 ] && ! grep -qF "$key" "$TMP/out" && ! grep -qF "$key" "$TMP/install.log"; then ok "access key is 32 chars and never printed or logged"; else bad "key leak or length"; fi
if said "http://10.0.0.5:31234" && said "$TMP/state/credentials" && said "Advanced: API key"; then ok "prints the URL, the credentials path and the first sign-in step"; else bad "final message"; cat "$TMP/out"; fi
if grep -q 'createSecret: true' "$TMP/state/values.yaml" && grep -q 'nvidiaDevicePlugin' "$TMP/state/values.yaml" && grep -q 'name: zynera$' "$TMP/state/values.yaml"; then ok "no-GPU profile disables GPU daemonsets and sets the namespace name"; else bad "values content"; fi

# 6. re-run reuses the key
firstkey=$key
FAKE_API_B64=$(printf %s "$key" | base64 | tr -d '\n')
FAKE_TOK_B64=$(printf %s tok | base64 | tr -d '\n')
export FAKE_API_B64 FAKE_TOK_B64
rc=0; run || rc=$?
if [ "$rc" -eq 0 ] && grep -qF "apiKey: \"$firstkey\"" "$TMP/state/values.yaml" && said "keeping its access key"; then ok "re-run keeps the existing access key (idempotent)"; else bad "re-run key"; cat "$TMP/out"; fi

# 7. no cluster: k3s is installed first
reset
rc=0; run || rc=$?
if [ "$rc" -eq 0 ] && logged "k3s-installed" && [ -f "$TMP/state/installed-k3s" ] && logged "helm upgrade"; then ok "no cluster: k3s installed, marker written, then Zynera"; else bad "k3s path ($rc)"; cat "$TMP/out"; fi

# 8. helm failure explains image problems and exits non-zero
reset; export FAKE_CLUSTER=1
rc=0; FAKE_HELM_FAIL=1 run || rc=$?
if [ "$rc" -eq 1 ] && said "cannot download their container image" && said "safe to repeat"; then ok "helm failure: plain-English image-pull hint and exit 1"; else bad "helm failure ($rc)"; fi
rc=0; FAKE_ROLLOUT_FAIL=1 run || rc=$?
if [ "$rc" -eq 1 ] && said "did not become ready"; then ok "health wait failure exits 1"; else bad "rollout failure ($rc)"; fi

# 8b. an unpullable chart stops before anything is changed
reset; export FAKE_CLUSTER=1
rc=0; FAKE_NO_CHART=1 run || rc=$?
if [ "$rc" -eq 1 ] && said "Cannot download the chart" && ! logged "helm upgrade" && [ ! -d "$TMP/state" ]; then ok "unpullable chart (helm present) stops the preflight"; else bad "chart check with helm ($rc)"; cat "$TMP/out"; fi
mv "$TMP/bin/helm" "$TMP/helm.off"; reset
rc=0; FAKE_CHART_CODE=401 run || rc=$?
if [ "$rc" -eq 1 ] && said "not publicly downloadable" && ! logged "k3s-installed"; then ok "private chart (no helm yet) stops before k3s is installed"; else bad "chart check without helm ($rc)"; cat "$TMP/out"; fi
mv "$TMP/helm.off" "$TMP/bin/helm"

# 9. uninstall
reset; export FAKE_CLUSTER=1 FAKE_RELEASE=1
rc=0; run --uninstall </dev/null || rc=$?
if [ "$rc" -eq 1 ] && ! logged "helm uninstall"; then ok "uninstall without --yes and no terminal refuses and changes nothing"; else bad "uninstall unconfirmed ($rc)"; fi
mkdir -p "$TMP/state"; : >"$TMP/state/installed-k3s"; : >"$TMP/state/credentials"
rc=0; run --uninstall --yes --remove-k3s || rc=$?
if [ "$rc" -eq 0 ] && logged "helm uninstall zynera -n zynera" && logged "delete namespace zynera" && logged "k3s-uninstalled" && [ ! -f "$TMP/state/credentials" ]; then ok "--uninstall --yes --remove-k3s removes release, namespace, k3s marker-gated, credentials"; else bad "uninstall ($rc)"; cat "$FAKE_LOG"; fi
rm -rf "$TMP/state"
rc=0; run --uninstall --yes --remove-k3s || rc=$?
if [ "$rc" -eq 0 ] && ! logged "k3s-uninstalled" && said "left alone"; then ok "k3s is left alone when this installer did not create it"; else bad "k3s guard ($rc)"; fi

# 10. shellcheck
if command -v shellcheck >/dev/null 2>&1; then
	if shellcheck -s sh "$ROOT/install.sh" && shellcheck -s bash "$ROOT/scripts/tests/install.test.sh"; then ok "shellcheck clean"; else bad "shellcheck"; fi
else
	echo "  skip shellcheck (not installed)"
fi

echo "install.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
