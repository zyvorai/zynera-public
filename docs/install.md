# Install

This page covers the one-command install. For hand-run Helm, see the end of the [README](../README.md#for-people-who-know-kubernetes).

## Before you start

You need a server you can sign in to as an administrator (a user who can run `sudo`):

- Ubuntu 22.04 or 24.04, or Debian, 64-bit Intel/AMD. Any machine where `kubectl get nodes` already works is also fine (Kubernetes 1.30 or newer).
- 8 GB of memory or more (16 GB recommended), 2 or more CPU cores (4 recommended), 30 GB or more of free disk.
- Outbound internet access over HTTPS (port 443).
- No GPU needed.

## 1. Check first

```sh
curl -fsSL https://zyvorai.github.io/zynera-public/install.sh | sudo sh -s -- --check
```

`--check` changes nothing. It reports memory, CPU, disk, free ports, internet access, and whether an NVIDIA GPU is
present, and it names a fix for every problem it finds. Lines marked `warn` will not stop the install; lines marked
`STOP` will.

## 2. Install

```sh
curl -fsSL https://zyvorai.github.io/zynera-public/install.sh | sudo sh
```

The chart and images are not anonymously pullable yet, and there is no source here to build them from, so on a machine without
access to them the installer stops at the check in step 1, before changing anything. See [Preview status](../README.md#preview-status).

What it does, in order:

1. Repeats the check.
2. If there is no Kubernetes cluster, installs k3s (a single-node cluster) with the official k3s installer.
3. If Helm is missing, downloads it from get.helm.sh and verifies its checksum.
4. Installs Zynera from `oci://ghcr.io/zyvorai/charts/zynera-core` into a namespace called `zynera`, with a try-out
   profile: web console on, plain HTTP, GPU daemonsets off when no GPU is found, a small AI model that runs on the CPU.
5. Waits until the API and the web console are ready.
6. Prints the web address and how to sign in.

The first run downloads many container images and a language model, so allow 10 to 20 minutes. Everything is logged to
`/var/log/zynera-install.log`.

It is safe to run again. A second run keeps your existing access key and upgrades in place.

## 3. Open it

The installer prints an address like `http://203.0.113.10:31234` (your server's address and a port chosen by
Kubernetes). Open it in a browser on a computer that can reach the server. If the page does not load, the port is
probably blocked by a firewall or a cloud security group: allow that one port.

Your sign-in details are in `/etc/zynera/credentials`, readable only by the administrator:

```sh
sudo cat /etc/zynera/credentials
```

On the sign-in page choose **Advanced: API key** and paste the access key. Then continue with [First steps](first-steps.md).

## Options

| Option | What it does |
|---|---|
| `--check` | Check only. Changes nothing. |
| `--uninstall` | Remove Zynera. See [Uninstall](uninstall.md). |
| `--yes` | Do not ask questions. |
| `--https` | Serve the console over HTTPS with a self-signed certificate (browsers will warn). |
| `--namespace NAME` | Use another namespace. |
| `--version X.Y.Z` | Use another chart version. |
| `--chart REF` | Use another chart, for example a local folder or file. |
| `--values FILE` | Add your own Helm values (applied last). |
| `--set key=value` | Add one Helm value; may be repeated. |
| `--force` | Continue even when a check fails. Not recommended. |

When you pipe the script into `sh`, pass options after `--`: `... | sudo sh -s -- --https`.

## What is not installed

The installer does not install NVIDIA drivers or the NVIDIA container toolkit, does not set up a domain name or a
trusted HTTPS certificate, and does not configure single sign-on. This is a try-out profile, not a production setup.
