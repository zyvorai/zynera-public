#!/bin/sh
# Zynera installer (preview). Installs Zynera on a bare Ubuntu/Debian server or an existing Kubernetes cluster.
#
#   curl -fsSL https://zyvorai.github.io/zynera-public/install.sh | sudo sh
#   curl -fsSL https://zyvorai.github.io/zynera-public/install.sh | sudo sh -s -- --check
#   curl -fsSL https://zyvorai.github.io/zynera-public/install.sh | sudo sh -s -- --uninstall --yes
#
# Copyright (c) 2027 ZyvorAI Labs Private Limited. All rights reserved. Distributed under the Zynera EULA (see LICENSE).
# POSIX sh. Log: /var/log/zynera-install.log. Secrets are never printed; the generated access key is written to a
# root-only file whose path is printed.
set -eu

ZYNERA_CHART="${ZYNERA_CHART:-oci://ghcr.io/zyvorai/charts/zynera-core}"
ZYNERA_CHART_VERSION="${ZYNERA_CHART_VERSION:-1.0.1}"
ZYNERA_NAMESPACE="${ZYNERA_NAMESPACE:-zynera}"
ZYNERA_RELEASE="${ZYNERA_RELEASE:-zynera}"
ZYNERA_LOG="${ZYNERA_LOG:-/var/log/zynera-install.log}"
ZYNERA_STATE_DIR="${ZYNERA_STATE_DIR:-/etc/zynera}"
ZYNERA_HELM_VERSION="${ZYNERA_HELM_VERSION:-v3.16.4}"
ZYNERA_K3S_CHANNEL="${ZYNERA_K3S_CHANNEL:-stable}"
ZYNERA_WAIT="${ZYNERA_WAIT:-20m}"
ZYNERA_OS_RELEASE="${ZYNERA_OS_RELEASE:-/etc/os-release}"
ZYNERA_MEMINFO="${ZYNERA_MEMINFO:-/proc/meminfo}"
ZYNERA_DISK_PATH="${ZYNERA_DISK_PATH:-/var/lib}"
ZYNERA_BIN_DIR="${ZYNERA_BIN_DIR:-/usr/local/bin}"
K3S_KUBECONFIG="${ZYNERA_K3S_KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"

# Conservative installer guidelines (not benchmarked): the bundled model server asks for 4 GiB by itself.
MIN_RAM_MB=7000      # below this: stop
WARN_RAM_MB=15000    # below this: warn
MIN_CPU=2
WARN_CPU=4
MIN_DISK_GB=30
WARN_DISK_GB=60

MODE=install
ASSUME_YES=0
FORCE=0
REMOVE_K3S=0
HTTPS=0
EXTRA_VALUES=""
EXTRA_SETS=""
NL='
'

if [ -t 1 ]; then
	B=$(printf '\033[1m'); G=$(printf '\033[32m'); Y=$(printf '\033[33m'); R=$(printf '\033[31m'); N=$(printf '\033[0m')
else
	B=""; G=""; Y=""; R=""; N=""
fi

usage() {
	cat <<'USAGE'
Zynera installer (preview)

Usage: install.sh [options]

  --check            Only check this machine and say what would happen. Changes nothing.
  --uninstall        Remove Zynera (asks first; add --yes to skip the question).
  --remove-k3s       With --uninstall: also remove the k3s cluster, but only if this installer put it there.
  --yes, -y          Do not ask questions.
  --force            Carry on even when a check fails (not recommended).
  --https            Serve the web console over HTTPS with a self-signed certificate (browser will warn).
  --namespace NAME   Kubernetes namespace to use (default: zynera).
  --version X.Y.Z    Chart version (default: 1.0.1).
  --chart REF        Chart reference or local path (default: oci://ghcr.io/zyvorai/charts/zynera-core).
  --values FILE      Extra Helm values file, applied last.
  --set key=value    Extra Helm value; may be repeated.
  --help, -h         Show this text.

Log file: /var/log/zynera-install.log
USAGE
}

log() { printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo -)" "$*" >>"$ZYNERA_LOG" 2>/dev/null || true; }
say() { printf '%s\n' "$*"; log "$*"; }
step() { printf '\n%s==>%s %s%s%s\n' "$B" "$N" "$B" "$*" "$N"; log "STEP $*"; }
ok() { printf '  %sok%s    %s\n' "$G" "$N" "$*"; log "ok $*"; }
note() { printf '  %s..%s    %s\n' "$B" "$N" "$*"; log ".. $*"; }
WARNS=0
FAILS=0
warn() {
	WARNS=$((WARNS + 1)); printf '  %swarn%s  %s\n' "$Y" "$N" "$1"
	if [ -n "${2:-}" ]; then printf '        Fix: %s\n' "$2"; fi
	log "warn $1 | ${2:-}"
}
fail() {
	FAILS=$((FAILS + 1)); printf '  %sSTOP%s  %s\n' "$R" "$N" "$1"
	if [ -n "${2:-}" ]; then printf '        Fix: %s\n' "$2"; fi
	log "FAIL $1 | ${2:-}"
}
die() {
	printf '\n%sError:%s %s\n' "$R" "$N" "$1" >&2
	if [ -n "${2:-}" ]; then printf 'Fix: %s\n' "$2" >&2; fi
	log "DIE $1 | ${2:-}"
	printf 'Details are in %s\n' "$ZYNERA_LOG" >&2
	exit 1
}
have() { command -v "$1" >/dev/null 2>&1; }

# Append command output to the log and keep it off the screen.
quiet() { "$@" >>"$ZYNERA_LOG" 2>&1; }

while [ $# -gt 0 ]; do
	case "$1" in
	--check) MODE=check ;;
	--uninstall) MODE=uninstall ;;
	--remove-k3s) REMOVE_K3S=1 ;;
	--yes | -y) ASSUME_YES=1 ;;
	--force) FORCE=1 ;;
	--https) HTTPS=1 ;;
	--namespace) [ $# -ge 2 ] || { echo "--namespace needs a value" >&2; exit 2; }; ZYNERA_NAMESPACE=$2; shift ;;
	--version) [ $# -ge 2 ] || { echo "--version needs a value" >&2; exit 2; }; ZYNERA_CHART_VERSION=$2; shift ;;
	--chart) [ $# -ge 2 ] || { echo "--chart needs a value" >&2; exit 2; }; ZYNERA_CHART=$2; shift ;;
	--values) [ $# -ge 2 ] || { echo "--values needs a file" >&2; exit 2; }; EXTRA_VALUES=$2; shift ;;
	--set) [ $# -ge 2 ] || { echo "--set needs key=value" >&2; exit 2; }; EXTRA_SETS="${EXTRA_SETS}${2}${NL}"; shift ;;
	--help | -h) usage; exit 0 ;;
	*) echo "Unknown option: $1" >&2; echo "Run with --help to see the options." >&2; exit 2 ;;
	esac
	shift
done

case "$ZYNERA_NAMESPACE" in
'' | *[!a-z0-9-]* | -*) echo "Invalid namespace '$ZYNERA_NAMESPACE': use lower-case letters, digits and dashes." >&2; exit 2 ;;
esac
if [ -n "$EXTRA_VALUES" ] && [ ! -f "$EXTRA_VALUES" ]; then echo "Values file not found: $EXTRA_VALUES" >&2; exit 2; fi

is_root() { [ "$(id -u 2>/dev/null || echo 1)" -eq 0 ]; }

if [ "$MODE" != check ]; then
	is_root || die "This step needs administrator rights." "Run it again with sudo, for example: curl -fsSL https://zyvorai.github.io/zynera-public/install.sh | sudo sh"
fi
if is_root; then
	mkdir -p "$(dirname "$ZYNERA_LOG")" 2>/dev/null || true
	: >>"$ZYNERA_LOG" 2>/dev/null || true
else
	ZYNERA_LOG="${TMPDIR:-/tmp}/zynera-install-check.log"
	: >>"$ZYNERA_LOG" 2>/dev/null || ZYNERA_LOG=/dev/null
fi
log "start mode=$MODE namespace=$ZYNERA_NAMESPACE chart=$ZYNERA_CHART version=$ZYNERA_CHART_VERSION"

# ---------------------------------------------------------------- cluster detection
CLUSTER=none
detect_cluster() {
	CLUSTER=none
	have kubectl || return 0
	if [ -n "${KUBECONFIG:-}" ] && kubectl cluster-info >/dev/null 2>&1; then CLUSTER=existing; return 0; fi
	if [ -f "$K3S_KUBECONFIG" ] && KUBECONFIG=$K3S_KUBECONFIG kubectl cluster-info >/dev/null 2>&1; then
		KUBECONFIG=$K3S_KUBECONFIG; export KUBECONFIG; CLUSTER=existing; return 0
	fi
	if kubectl cluster-info >/dev/null 2>&1; then CLUSTER=existing; fi
	return 0
}

# ---------------------------------------------------------------- preflight
check_os() {
	os_id=unknown
	os_name=unknown
	if [ -r "$ZYNERA_OS_RELEASE" ]; then
		os_id=$(sed -n 's/^ID=//p' "$ZYNERA_OS_RELEASE" | tr -d '"' | head -n 1)
		os_name=$(sed -n 's/^PRETTY_NAME=//p' "$ZYNERA_OS_RELEASE" | tr -d '"' | head -n 1)
	fi
	case "$os_id" in
	ubuntu | debian) ok "Operating system: $os_name" ;;
	*)
		if [ "$CLUSTER" = existing ]; then
			ok "Operating system: ${os_name:-unknown} (fine, an existing cluster is used)"
		else
			fail "This installer sets up a new cluster only on Ubuntu or Debian (found: ${os_name:-unknown})." "Use Ubuntu 22.04 or 24.04, or point kubectl at an existing Kubernetes cluster and run this again."
		fi
		;;
	esac
	arch=$(uname -m 2>/dev/null || echo unknown)
	case "$arch" in
	x86_64 | amd64) ok "Processor type: $arch" ;;
	*) fail "Zynera container images are built for 64-bit Intel/AMD (x86_64) only; this machine is $arch." "Use an x86_64 server." ;;
	esac
}

check_resources() {
	cpus=$(nproc 2>/dev/null || echo 0)
	if [ "$cpus" -lt "$MIN_CPU" ]; then
		fail "Only $cpus CPU core(s); at least $MIN_CPU are needed." "Resize the server to at least $WARN_CPU CPU cores."
	elif [ "$cpus" -lt "$WARN_CPU" ]; then
		warn "$cpus CPU cores. It should work but will feel slow; $WARN_CPU or more is better." "Add CPU cores if the console is sluggish."
	else
		ok "$cpus CPU cores"
	fi

	mem_kb=$(awk '/^MemTotal:/ {print $2}' "$ZYNERA_MEMINFO" 2>/dev/null || echo 0)
	mem_mb=$((${mem_kb:-0} / 1024))
	if [ "$mem_mb" -lt "$MIN_RAM_MB" ]; then
		fail "Only $((mem_mb / 1024)) GB of memory; at least 8 GB is needed (16 GB recommended)." "Use a server with 16 GB of memory."
	elif [ "$mem_mb" -lt "$WARN_RAM_MB" ]; then
		warn "$((mem_mb / 1024)) GB of memory. 16 GB is recommended; some parts may restart under load." "Move to a 16 GB server if you see pods restarting."
	else
		ok "$((mem_mb / 1024)) GB of memory"
	fi

	dpath=$ZYNERA_DISK_PATH
	[ -d "$dpath" ] || dpath=/
	disk_kb=$(df -Pk "$dpath" 2>/dev/null | awk 'NR==2 {print $4}')
	disk_gb=$((${disk_kb:-0} / 1024 / 1024))
	if [ "$disk_gb" -lt "$MIN_DISK_GB" ]; then
		fail "Only $disk_gb GB of free disk space on $dpath; at least $MIN_DISK_GB GB is needed (container images and the AI model)." "Free up space or attach a bigger disk."
	elif [ "$disk_gb" -lt "$WARN_DISK_GB" ]; then
		warn "$disk_gb GB free on $dpath. $WARN_DISK_GB GB or more is comfortable." "Free up space if the install runs out of disk."
	else
		ok "$disk_gb GB of free disk space"
	fi
}

port_busy() {
	if have ss; then
		ss -ltn 2>/dev/null | awk -v p=":$1" '$4 ~ p"$" {f=1} END {exit !f}'
	elif have netstat; then
		netstat -ltn 2>/dev/null | awk -v p=":$1" '$4 ~ p"$" {f=1} END {exit !f}'
	else
		return 1
	fi
}

check_ports() {
	if [ "$CLUSTER" != none ]; then ok "Network ports: not checked (an existing cluster is used)"; return 0; fi
	if ! have ss && ! have netstat; then note "Port check skipped (neither ss nor netstat is installed)"; return 0; fi
	for p in 6443 10250; do
		if port_busy "$p"; then
			fail "Port $p is already used by another program, and the new cluster needs it." "Stop that program (see: sudo ss -ltnp | grep :$p) or point kubectl at an existing cluster."
		else
			ok "Port $p is free"
		fi
	done
}

reach() { # url
	code=$(curl -s -o /dev/null -m 10 -w '%{http_code}' "$1" 2>/dev/null || true)
	[ -n "$code" ] && [ "$code" != 000 ]
}

check_internet() {
	if ! have curl; then
		fail "The tool 'curl' is missing." "Install it: sudo apt-get update && sudo apt-get install -y curl"
		return 0
	fi
	if reach https://ghcr.io/v2/; then
		ok "Can reach ghcr.io (container images)"
	else
		fail "Cannot reach ghcr.io, where the Zynera images and chart live." "Check the server's internet access, proxy and firewall (outbound HTTPS, port 443). No internet at all? See docs/airgapped.md."
	fi
	if [ "$CLUSTER" = none ]; then
		if reach https://get.k3s.io; then
			ok "Can reach get.k3s.io (cluster installer)"
		else
			fail "Cannot reach get.k3s.io, needed to install the cluster." "Allow outbound HTTPS to get.k3s.io and github.com, or install Kubernetes yourself first."
		fi
	fi
	if ! have helm; then
		if reach https://get.helm.sh; then
			ok "Can reach get.helm.sh (Helm download)"
		else
			fail "Cannot reach get.helm.sh, needed to download Helm." "Allow outbound HTTPS to get.helm.sh or install Helm 3 yourself."
		fi
	fi
}

# Ask for the chart before anything is installed. With Helm present its registry login is used; otherwise the request
# is anonymous, which is also how a freshly installed Helm would download it. Only ghcr.io is probed without Helm.
check_chart() {
	fix="The chart must be public, or this machine signed in (helm registry login ghcr.io). See docs/troubleshooting.md, or pass --chart with a local copy."
	case "$ZYNERA_CHART" in oci://*) ;; *) return 0 ;; esac
	if have helm; then
		if quiet helm show chart "$ZYNERA_CHART" --version "$ZYNERA_CHART_VERSION"; then
			ok "The Zynera chart can be downloaded"
		else
			fail "Cannot download the chart $ZYNERA_CHART version $ZYNERA_CHART_VERSION." "$fix"
		fi
		return 0
	fi
	case "$ZYNERA_CHART" in oci://ghcr.io/*) ;; *) return 0 ;; esac
	have curl || return 0
	repo=${ZYNERA_CHART#oci://ghcr.io/}
	code=$(curl -s -o /dev/null -m 10 -w '%{http_code}' "https://ghcr.io/token?scope=repository:$repo:pull&service=ghcr.io" 2>/dev/null || true)
	case "$code" in
	200) ok "The Zynera chart is publicly available" ;;
	401 | 403 | 404) fail "The chart $ZYNERA_CHART is not publicly downloadable." "$fix" ;;
	*) note "Could not check whether the chart can be downloaded." ;;
	esac
}

HAS_GPU=0
detect_gpu() {
	if have nvidia-smi && nvidia-smi -L >/dev/null 2>&1; then
		HAS_GPU=1
	elif have lspci && lspci 2>/dev/null | grep -qi 'nvidia'; then
		HAS_GPU=2
	fi
	case "$HAS_GPU" in
	1) ok "NVIDIA GPU found and the driver works. GPU features can be used later (this installer does not set up GPU drivers)." ;;
	2) note "An NVIDIA card is present but its driver is not working. Not needed for the try-out; install the NVIDIA driver and container toolkit later for GPU features." ;;
	*) note "No NVIDIA GPU found. That is fine: the try-out runs a small AI model on the CPU and uses built-in simulators." ;;
	esac
}

check_tools() {
	if [ "$CLUSTER" = none ]; then
		if have systemctl; then ok "systemd present"; else fail "systemd is required to run the new cluster." "Use a standard Ubuntu or Debian server (not a minimal container)."; fi
		note "No Kubernetes cluster found: a single-node cluster (k3s) will be installed first."
	else
		note "Existing Kubernetes cluster found: Zynera will be installed there ($(kubectl config current-context 2>/dev/null || echo current context))."
		kver=$(kubectl get nodes -o 'jsonpath={.items[0].status.nodeInfo.kubeletVersion}' 2>/dev/null || true)
		kminor=$(printf '%s' "$kver" | sed -n 's/^v1\.\([0-9][0-9]*\).*/\1/p')
		if [ -z "$kminor" ]; then
			note "Could not read the Kubernetes version; the chart needs 1.30 or newer."
		elif [ "$kminor" -lt 30 ]; then
			fail "This cluster runs Kubernetes $kver; Zynera needs 1.30 or newer." "Upgrade the cluster, or run the installer on a fresh server so it can set up its own."
		else
			ok "Kubernetes $kver"
		fi
	fi
}

preflight() {
	step "Checking this machine"
	detect_cluster
	check_os
	check_resources
	check_tools
	check_ports
	check_internet
	check_chart
	detect_gpu
	if [ "$FAILS" -gt 0 ]; then
		printf '\n%s%d problem(s) must be fixed first.%s Nothing has been changed.\n' "$R" "$FAILS" "$N"
		if [ "$FORCE" -eq 1 ] && [ "$MODE" = install ]; then printf 'Continuing anyway because of --force.\n'; return 0; fi
		return 1
	fi
	if [ "$WARNS" -gt 0 ]; then printf '\nChecks passed with %d warning(s).\n' "$WARNS"; else printf '\nAll checks passed.\n'; fi
	return 0
}

# ---------------------------------------------------------------- install steps
install_k3s() {
	if [ "$CLUSTER" = existing ]; then ok "Using the existing Kubernetes cluster"; return 0; fi
	step "Installing a single-node Kubernetes cluster (k3s)"
	note "This takes a minute or two."
	if ! (curl -sfL https://get.k3s.io | INSTALL_K3S_CHANNEL=$ZYNERA_K3S_CHANNEL sh -s - >>"$ZYNERA_LOG" 2>&1); then
		die "Installing k3s failed." "See $ZYNERA_LOG. Common cause: no internet access to get.k3s.io or github.com."
	fi
	mkdir -p "$ZYNERA_STATE_DIR" && chmod 700 "$ZYNERA_STATE_DIR"
	: >"$ZYNERA_STATE_DIR/installed-k3s"
	KUBECONFIG=$K3S_KUBECONFIG
	export KUBECONFIG
	i=0
	while [ "$i" -lt 60 ]; do
		# "get nodes" succeeds with "No resources found" before k3s registers its node, so wait for a node name.
		if [ -n "$(kubectl get nodes -o name 2>/dev/null)" ]; then break; fi
		i=$((i + 1))
		sleep "${ZYNERA_POLL_SLEEP:-3}"
	done
	quiet kubectl wait --for=condition=Ready node --all --timeout=180s || die "The new cluster did not become ready." "Check: sudo systemctl status k3s"
	ok "Cluster is ready"
	CLUSTER=existing
}

install_helm() {
	if have helm; then ok "Helm is already installed"; return 0; fi
	step "Installing Helm"
	case "$(uname -m)" in aarch64 | arm64) harch=arm64 ;; *) harch=amd64 ;; esac
	tmp=$(mktemp -d)
	tarball="helm-${ZYNERA_HELM_VERSION}-linux-${harch}.tar.gz"
	curl -fsSL -o "$tmp/$tarball" "https://get.helm.sh/$tarball" >>"$ZYNERA_LOG" 2>&1 || { rm -rf "$tmp"; die "Could not download Helm." "Check internet access to get.helm.sh."; }
	curl -fsSL -o "$tmp/$tarball.sha256sum" "https://get.helm.sh/$tarball.sha256sum" >>"$ZYNERA_LOG" 2>&1 || { rm -rf "$tmp"; die "Could not download the Helm checksum." "Check internet access to get.helm.sh."; }
	want=$(awk '{print $1}' "$tmp/$tarball.sha256sum")
	if have sha256sum; then got=$(sha256sum "$tmp/$tarball" | awk '{print $1}'); else got=$(shasum -a 256 "$tmp/$tarball" | awk '{print $1}'); fi
	if [ -z "$want" ] || [ "$want" != "$got" ]; then
		rm -rf "$tmp"
		die "The downloaded Helm file failed its checksum test, so it was not installed." "Try again; if it repeats, install Helm 3 yourself."
	fi
	if ! { tar -xzf "$tmp/$tarball" -C "$tmp" && install -m 0755 "$tmp/linux-$harch/helm" "$ZYNERA_BIN_DIR/helm"; }; then
		rm -rf "$tmp"
		die "Could not install Helm." "See $ZYNERA_LOG."
	fi
	rm -rf "$tmp"
	ok "Helm installed"
}

gen_secret() {
	if have openssl; then
		openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | head -c 32
	else
		LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 32
	fi
}

existing_secret() { # key -> value, empty if none
	kubectl -n "$ZYNERA_NAMESPACE" get secret zynera-api-gateway-secret -o "jsonpath={.data.$1}" 2>/dev/null | base64 -d 2>/dev/null || true
}

API_KEY=""
INT_TOKEN=""
REUSED=0
write_values() { # file
	vf=$1
	API_KEY=$(existing_secret api-key)
	INT_TOKEN=$(existing_secret internal-service-token)
	REUSED=1
	if [ -z "$API_KEY" ] || [ -z "$INT_TOKEN" ]; then
		REUSED=0
		API_KEY=$(gen_secret)
		INT_TOKEN=$(gen_secret)
	fi
	tls=false
	if [ "$HTTPS" -eq 1 ]; then tls=true; fi
	(
		umask 077
		cat >"$vf" <<VALUES
# Generated by the Zynera installer. Contains secrets: keep this file private.
namespace:
  create: false
  name: $ZYNERA_NAMESPACE
auth:
  createSecret: true
  apiKey: "$API_KEY"
  internalServiceToken: "$INT_TOKEN"
webUi:
  enabled: true
  service:
    type: NodePort
tls:
  enabled: $tls
ollama:
  pullModels:
    - qwen2.5:3b
    - nomic-embed-text
# Demo and channel services are examples, not the platform: leave them off (turn on with --set).
coreBankingSim:
  enabled: false
orderSim:
  enabled: false
whatsappGateway:
  enabled: false
VALUES
		if [ "$HAS_GPU" -ne 1 ]; then
			cat >>"$vf" <<NOGPU
nvidiaDevicePlugin:
  enabled: false
dcgmExporter:
  enabled: false
gpuNodeAgent:
  enabled: false
cudaManager:
  enabled: false
NOGPU
		fi
	)
}

install_zynera() {
	step "Installing Zynera ($ZYNERA_RELEASE, version $ZYNERA_CHART_VERSION)"
	mkdir -p "$ZYNERA_STATE_DIR" && chmod 700 "$ZYNERA_STATE_DIR"
	vf="$ZYNERA_STATE_DIR/values.yaml"
	write_values "$vf"
	if [ "$REUSED" -eq 1 ]; then note "Existing installation found: keeping its access key."; else note "Generated a new access key."; fi
	kubectl create namespace "$ZYNERA_NAMESPACE" --dry-run=client -o yaml 2>>"$ZYNERA_LOG" | quiet kubectl apply -f - || die "Could not create the namespace '$ZYNERA_NAMESPACE'." "See $ZYNERA_LOG."
	set -- upgrade --install "$ZYNERA_RELEASE" "$ZYNERA_CHART"
	case "$ZYNERA_CHART" in oci://*) set -- "$@" --version "$ZYNERA_CHART_VERSION" ;; esac
	set -- "$@" --namespace "$ZYNERA_NAMESPACE" -f "$vf"
	if [ -n "$EXTRA_VALUES" ]; then set -- "$@" -f "$EXTRA_VALUES"; fi
	oldifs=$IFS
	IFS=$NL
	for kv in $EXTRA_SETS; do
		if [ -n "$kv" ]; then set -- "$@" --set "$kv"; fi
	done
	IFS=$oldifs
	set -- "$@" --wait --timeout "$ZYNERA_WAIT"
	note "Downloading and starting everything. This can take 10 to 20 minutes on the first run."
	if ! quiet helm "$@"; then
		report_pull_problems
		die "Zynera did not finish starting." "Run: sudo kubectl -n $ZYNERA_NAMESPACE get pods   (see docs/troubleshooting.md). Fix the cause and run this installer again; it is safe to repeat."
	fi
	ok "Zynera is installed"
	(
		umask 077
		{
			printf 'Zynera sign-in (keep private)\n'
			printf 'user: admin\n'
			printf 'access key: %s\n' "$API_KEY"
		} >"$ZYNERA_STATE_DIR/credentials"
	)
	chmod 600 "$ZYNERA_STATE_DIR/credentials"
}

report_pull_problems() {
	n=$(kubectl -n "$ZYNERA_NAMESPACE" get pods --no-headers 2>/dev/null | grep -cE 'ImagePullBackOff|ErrImagePull' || true)
	if [ "${n:-0}" -gt 0 ]; then
		printf '\n%s%s pod(s) cannot download their container image.%s This usually means the images are not public yet, or the server cannot reach ghcr.io.\n' "$Y" "$n" "$N"
		log "image pull problems: $n"
	fi
}

wait_healthy() {
	step "Waiting for the web console and API to be ready"
	for d in zynera-api-gateway zynera-ui; do
		if quiet kubectl -n "$ZYNERA_NAMESPACE" rollout status "deploy/$d" --timeout=300s; then
			ok "$d is ready"
		else
			report_pull_problems
			die "$d did not become ready." "Run: sudo kubectl -n $ZYNERA_NAMESPACE describe deploy $d   (see docs/troubleshooting.md)"
		fi
	done
}

server_ip() {
	ip=$(kubectl get nodes -o 'jsonpath={.items[0].status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null || true)
	[ -n "$ip" ] || ip=$(hostname -I 2>/dev/null | awk '{print $1}')
	printf '%s' "${ip:-<this-server-address>}"
}

print_done() {
	ip=$(server_ip)
	if [ "$HTTPS" -eq 1 ]; then
		port=30443
		url="https://$ip:$port"
	else
		port=$(kubectl -n "$ZYNERA_NAMESPACE" get svc zynera-ui -o 'jsonpath={.spec.ports[0].nodePort}' 2>/dev/null || true)
		url="http://$ip:${port:-<port>}"
	fi
	cat <<DONE

${G}${B}Zynera is ready.${N}

  Open this address in a web browser:   ${B}${url}${N}

  First sign-in:
    1. On the sign-in page choose "Advanced: API key" and paste your access key.
    2. Your access key is in this file (only the administrator of this server can read it):
         $ZYNERA_STATE_DIR/credentials
       Show it with:  sudo cat $ZYNERA_STATE_DIR/credentials
    3. The first chat answer can take a few minutes while the AI model finishes downloading.

  If the page does not load, open port ${port:-shown above} in this server's firewall or cloud security group.
  This is a preview for trying Zynera out. Traffic is not encrypted unless you used --https.

  Check it any time:   sudo kubectl -n $ZYNERA_NAMESPACE get pods
  Remove it:           curl -fsSL https://zyvorai.github.io/zynera-public/install.sh | sudo sh -s -- --uninstall
  Log of this install: $ZYNERA_LOG
DONE
}

# ---------------------------------------------------------------- uninstall
confirm() {
	if [ "$ASSUME_YES" -eq 1 ]; then return 0; fi
	if [ -r /dev/tty ] && [ -w /dev/tty ]; then
		printf '%s [y/N] ' "$1" >/dev/tty
		read -r ans </dev/tty || ans=n
		case "$ans" in y | Y | yes | YES) return 0 ;; esac
		return 1
	fi
	return 1
}

do_uninstall() {
	step "Removing Zynera"
	detect_cluster
	if [ "$CLUSTER" = none ]; then
		say "No Kubernetes cluster is reachable, so there is nothing to remove from it."
	else
		confirm "This deletes Zynera and all of its data (settings, chat history, downloaded models) from namespace '$ZYNERA_NAMESPACE'. Continue?" || { echo "Not confirmed. Nothing was changed. Add --yes to skip the question." >&2; exit 1; }
		if have helm && helm status "$ZYNERA_RELEASE" -n "$ZYNERA_NAMESPACE" >/dev/null 2>&1; then
			quiet helm uninstall "$ZYNERA_RELEASE" -n "$ZYNERA_NAMESPACE" || die "helm uninstall failed." "See $ZYNERA_LOG."
			ok "Zynera release removed"
		else
			note "No Zynera release named '$ZYNERA_RELEASE' in '$ZYNERA_NAMESPACE'"
		fi
		quiet kubectl delete namespace "$ZYNERA_NAMESPACE" --ignore-not-found --wait=false || true
		ok "Namespace '$ZYNERA_NAMESPACE' is being deleted"
	fi
	rm -f "$ZYNERA_STATE_DIR/credentials" "$ZYNERA_STATE_DIR/values.yaml"
	if [ "$REMOVE_K3S" -eq 1 ]; then
		if [ -f "$ZYNERA_STATE_DIR/installed-k3s" ] && [ -x "$ZYNERA_BIN_DIR/k3s-uninstall.sh" ]; then
			confirm "Also remove the k3s cluster this installer created?" || { echo "k3s kept." >&2; exit 0; }
			quiet "$ZYNERA_BIN_DIR/k3s-uninstall.sh" || die "k3s uninstall failed." "See $ZYNERA_LOG."
			rm -f "$ZYNERA_STATE_DIR/installed-k3s"
			ok "k3s removed"
		else
			note "k3s was not installed by this installer, so it was left alone."
		fi
	fi
	say "Done."
}

# ---------------------------------------------------------------- main
case "$MODE" in
check)
	printf '%sZynera check%s (nothing will be changed)\n' "$B" "$N"
	rc=0
	preflight || rc=$?
	exit "$rc"
	;;
uninstall)
	do_uninstall
	exit 0
	;;
esac

printf '%sZynera installer%s (preview)\n' "$B" "$N"
preflight || exit 1
install_k3s
install_helm
install_zynera
wait_healthy
print_done
log "finished ok"
