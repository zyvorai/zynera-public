<div align="center">

<img src="docs/assets/hero.svg" width="100%" alt="Zynera: the Kubernetes brain for AI infrastructure. Preview: installer and docs.">

[![Status](https://img.shields.io/badge/status-preview-orange)](#preview-status)
[![License: Zyvor Production Licence v2.0](https://img.shields.io/badge/license-Zyvor_Production_Licence_v2.0-0071e3)](LICENSE)

<a href="#quickstart">Quickstart</a> &nbsp;·&nbsp; [Documentation](docs/install.md) &nbsp;·&nbsp; [Website](https://zyvorai.github.io/zynera-public/)

</div>

**One console for your GPUs, models and clusters, with an AI operations assistant built in.** Try it on a single server with one command. No Kubernetes knowledge needed.

> **This repository distributes an installer, documentation and a project site. It contains no source code.**
> <a id="preview-status"></a>**Status: preview.** The installer and the docs are public. The Zynera container images (`ghcr.io/zyvorai/zynera-*`) and the Helm chart (`oci://ghcr.io/zyvorai/charts/zynera-core`) must be published as public packages before the installer can finish on a machine that is not signed in to GitHub. If the chart cannot be downloaded, the installer says so in its first check and changes nothing. If only the images are private, it still gets as far as the image download and stops there. Details: [docs/PUBLISHING.md](docs/PUBLISHING.md).

<img src="site/screens/command-center.jpg" alt="Zynera Command Center: fleet state, nodes, GPUs, jobs and uptime, with a box to ask Zynera Ops" width="100%">

*Sample data. These screenshots were captured from the console's own test fixtures, not from a customer or a live cluster, so the numbers are illustrative. More pages, including the commercial layer, are on the [project site](https://zyvorai.github.io/zynera-public/#console).*

<a id="install"></a>

## Quickstart

Three steps on a fresh Ubuntu or Debian server (or any machine where `kubectl` already works).

**Today the check in step 1 stops at the chart, and nothing is installed,** unless this machine is signed in to a registry account with access: the chart and images were still not public when checked on 2026-12-25.

**1. Check the server.** This changes nothing and tells you in plain English what to fix.

```sh
curl -fsSL https://zyvorai.github.io/zynera-public/install.sh | sudo sh -s -- --check
```

**2. Install.** If there is no Kubernetes cluster yet, the installer sets up a small one (k3s) first. The first run takes 10 to 20 minutes while images download.

```sh
curl -fsSL https://zyvorai.github.io/zynera-public/install.sh | sudo sh
```

**3. Open it and sign in.** The installer prints a web address. Choose **Advanced: API key** on the sign-in page and paste your access key. The key is saved in a file only the server administrator can read.

```sh
sudo cat /etc/zynera/credentials
```

Run it again any time; it is safe to repeat and keeps your access key. Remove everything with `--uninstall` ([how](docs/uninstall.md)). You can read the script before you run it: [install.sh](install.sh).

New to this? Start with [First steps](docs/first-steps.md). Something wrong? See [Troubleshooting](docs/troubleshooting.md).

## What you get

<table>
<tr>
<td width="50%" valign="top">

**Console and API**<br>
GPU and Kubernetes views, models, cost and security pages, one engine behind the UI, the API and the CLI.

</td>
<td width="50%" valign="top">

**Zyra, an AI operations assistant**<br>
It answers from your cluster. Changes it proposes go through an approval step before anything is applied.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**A local AI platform**<br>
A bundled model server (Ollama) runs a small chat model on the CPU, with a vector store (Qdrant) for chat-with-your-documents. No outside key needed. The installer pulls `qwen2.5:3b` for chat and `nomic-embed-text` for document embeddings.

</td>
<td width="50%" valign="top">

**Guardrails**<br>
Inline screening for personal data and prompt injection on the OpenAI-compatible endpoint (`/v1`).

</td>
</tr>
<tr>
<td width="50%" valign="top">

**GPU features**<br>
Inventory, scheduling pools and monitoring for NVIDIA GPUs. These need GPU nodes with working drivers; the installer detects a GPU but does not install drivers.

</td>
<td width="50%" valign="top">

**Operators and simulators**<br>
Kubernetes operators for GPU, AI jobs, storage, network, quota and virtualization, and demo back ends so you can see the platform react without real systems. The simulators are not real systems.

</td>
</tr>
</table>

The full feature list lives in the product documentation that ships with the console. This repository does not republish it.

## Requirements

| | Minimum | Recommended |
|---|---|---|
| Server | Ubuntu or Debian, 64-bit Intel/AMD (or an existing Kubernetes 1.30+ cluster) | Ubuntu 22.04 or 24.04 |
| Memory | 8 GB | 16 GB |
| CPU | 2 cores | 4 cores or more |
| Free disk | 30 GB | 60 GB or more |
| Network | Outbound HTTPS to `ghcr.io`, `get.k3s.io`, `get.helm.sh` | |
| GPU | Not required | NVIDIA GPU with a working driver, for GPU features |

These are conservative guidelines used by the installer check. They are not benchmarks.

## Preview status

What is true today, stated plainly.

| Part | State |
|---|---|
| Installer (`install.sh`), docs, site | Public, tested against fake tools (see [scripts/tests](scripts/tests/install.test.sh)). |
| Container images `ghcr.io/zyvorai/zynera-*` | Published by the private build; **not anonymously pullable until made public** (checked 2026-12-19: anonymous pulls returned 403, denied). |
| Helm chart `oci://ghcr.io/zyvorai/charts/zynera-core` | **Not anonymously pullable** (checked 2026-12-19: an anonymous request returned 403, denied). |
| End-to-end install from the public registry on a clean server | **Not yet verified**, because of the two rows above. |
| Try-out profile | Single node, plain HTTP by default, no high availability. Not for production. |
| Supply chain | No signed release yet: no published checksums, signatures or SBOM. |
| Features that need GPUs, a vector store, or your own identity provider | Depend on your environment; not all have been verified on a clean try-out install. |

<a id="for-people-who-know-kubernetes"></a>

## For people who know Kubernetes

<details>
<summary>Install with Helm by hand</summary>

The installer is a thin wrapper around Helm. The equivalent by hand:

The chart is not anonymously pullable yet (see [Preview status](#preview-status)), and this repository has no source to build from, so this command works only if your account has been given access.

```sh
helm upgrade --install zynera oci://ghcr.io/zyvorai/charts/zynera-core \
  --version 1.0.1 --namespace zynera --create-namespace \
  --set namespace.create=false --set namespace.name=zynera \
  --set auth.createSecret=true --set auth.apiKey=<generate> --set auth.internalServiceToken=<generate> \
  --set webUi.enabled=true --set webUi.service.type=NodePort --set tls.enabled=false
```

Notes: the chart places resources in `namespace.name`, not the Helm release namespace, so set both. The installer also turns the GPU daemonsets off when no GPU is found and limits the model pull list. Run `install.sh --help` for flags (`--chart`, `--version`, `--values`, `--set`, `--https`, `--namespace`). Air-gapped: [docs/airgapped.md](docs/airgapped.md).

</details>

## Documentation

| Topic | Pages |
|---|---|
| Start | [Install](docs/install.md) · [First steps](docs/first-steps.md) · [Uninstall](docs/uninstall.md) |
| Help | [Troubleshooting](docs/troubleshooting.md) · [FAQ](docs/faq.md) |
| Operate | [Air-gapped](docs/airgapped.md) · [Components](docs/components.md) · [Console tour](docs/console-tour.md) |
| Project | [About](docs/about.md) · [Publishing (for the owner)](docs/PUBLISHING.md) |

## Built by ZyvorAI Labs

<a href="https://www.nvidia.com/en-us/startups/"><img src="site/assets/nvidia-inception.png" alt="NVIDIA Inception Program badge" width="150"></a>

Zynera is built by [ZyvorAI Labs](https://zyvor.dev), a member of the [NVIDIA Inception](https://www.nvidia.com/en-us/startups/) program for startups. Zynera's GPU inventory, scheduling pools and monitoring target NVIDIA GPUs. Membership in the program is not an endorsement or a certification of Zynera by NVIDIA. NVIDIA and the NVIDIA Inception badge are trademarks of NVIDIA Corporation. More: [About](docs/about.md).

## Licence

**Free** on up to 3 nodes for your own use, production included.\
**Free to evaluate** for 60 days on any number of nodes (not for production).\
**Anything else** needs a paid order: [pricing](https://zyvor.dev/pricing) · sales@zyvor.dev

Covered by the [Zyvor Production Licence v2.0](LICENSE) with the
[Free Use Addendum](FREE-USE-ADDENDUM.md). Those files are the terms; this is a summary.
Earlier releases keep the licence they shipped with.
