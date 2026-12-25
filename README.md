<div align="center">

<a href="https://zyvorai.github.io/zynera-public/"><img src="site/social/og.png" alt="Zynera: the Kubernetes brain for AI infrastructure" width="100%"></a>

# Zynera

### The Kubernetes brain for AI infrastructure.

**One console for your GPUs, models and clusters, with an AI operations assistant built in.** Try it on a single server with one command. No Kubernetes knowledge needed.

[![Status](https://img.shields.io/badge/status-preview-orange)](#preview-status)
[![Install](https://img.shields.io/badge/install-one%20command-0071e3)](#install)
[![Platform](https://img.shields.io/badge/Ubuntu%20%C2%B7%20Debian-amd64-30d158)](#requirements)
[![Helm](https://img.shields.io/badge/Helm-OCI%20chart-0f1689?logo=helm&logoColor=white)](#for-people-who-know-kubernetes)
[![License: Zyvor Production v2.0](https://img.shields.io/badge/License-Zyvor%20Production%20v2.0-0071e3)](LICENSE)

<a href="https://www.nvidia.com/en-us/startups/"><img src="site/assets/nvidia-inception.png" alt="NVIDIA Inception Program badge" width="150"></a>

<sub>ZyvorAI Labs is a member of NVIDIA Inception. This is not an endorsement or a certification of Zynera by NVIDIA.</sub>

[![Install in 3 steps](https://img.shields.io/badge/Install_in_3_steps-0071e3?style=for-the-badge)](#install)
[![Read the docs](https://img.shields.io/badge/Read_the_docs-1d1d1f?style=for-the-badge)](docs/install.md)
[![Website](https://img.shields.io/badge/Website-5e5ce6?style=for-the-badge)](https://zyvorai.github.io/zynera-public/)

</div>

> **This repository distributes an installer, documentation and a project site. It contains no source code.**
> <a id="preview-status"></a>**Status: preview.** The installer and the docs are public. The Zynera container images (`ghcr.io/zyvorai/zynera-*`) and the Helm chart (`oci://ghcr.io/zyvorai/charts/zynera-core`) must be published as public packages before the installer can finish on a machine that is not signed in to GitHub. If they are not public yet, the installer sets up Kubernetes and Helm, then stops because the images cannot be downloaded, and says so. Details: [docs/PUBLISHING.md](docs/PUBLISHING.md).

## Screenshots

<table>
<tr><td colspan="2"><img src="site/screens/command-center.jpg" alt="Zynera Command Center: fleet state, nodes, GPUs, jobs and uptime, with a box to ask Zynera Ops"><br><b>Command Center.</b> Fleet state on one page, with a box to ask Zynera Ops a question or run a command.</td></tr>
<tr><td width="50%"><img src="site/screens/mission-control.jpg" alt="Zynera Mission Control: model catalog, deployments, training jobs and spend today"><br><b>Mission Control.</b> The AI plane from model catalog to serving.</td><td width="50%"><img src="site/screens/gpu-operations.jpg" alt="Zynera AI GPU Operations: devices, available GPUs, queue and hosts"><br><b>AI GPU Operations.</b> Accelerators per host, and what is waiting in the queue.</td></tr>
</table>

*Sample data. These screenshots were captured from the console's own test fixtures, not from a customer or a live cluster, so the numbers are illustrative. More pages, including the commercial layer, are on the [project site](https://zyvorai.github.io/zynera-public/#console).*

## Install

Three steps on a fresh Ubuntu or Debian server (or any machine where `kubectl` already works).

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

Zynera is a control plane for GPU and AI infrastructure on Kubernetes. A try-out install runs about 20 services, among them:

- **A web console and an API.** GPU and Kubernetes views, models, cost and security pages, one engine behind the UI, the API and the CLI.
- **Zyra, an AI operations assistant.** It answers from your cluster. Changes it proposes go through an approval step before anything is applied.
- **A local AI platform, no outside key needed.** A bundled model server (Ollama) runs a small chat model on the CPU, with a vector store (Qdrant) for chat-with-your-documents. The installer pulls `qwen2.5:3b` for chat and `nomic-embed-text` for document embeddings.
- **Guardrails.** Inline screening for personal data and prompt injection on the OpenAI-compatible endpoint (`/v1`).
- **GPU features.** Inventory, scheduling pools and monitoring for NVIDIA GPUs. These need GPU nodes with working drivers; the installer detects a GPU but does not install drivers.
- **Operators and simulators.** Kubernetes operators for GPU, AI jobs, storage, network, quota and virtualization, and demo back ends (orders, banking, health records and others) so you can see the platform react without real systems. The simulators are not real systems.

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

## For people who know Kubernetes

The installer is a thin wrapper around Helm. The equivalent by hand:

```sh
helm upgrade --install zynera oci://ghcr.io/zyvorai/charts/zynera-core \
  --version 1.0.1 --namespace zynera --create-namespace \
  --set namespace.create=false --set namespace.name=zynera \
  --set auth.createSecret=true --set auth.apiKey=<generate> --set auth.internalServiceToken=<generate> \
  --set webUi.enabled=true --set webUi.service.type=NodePort --set tls.enabled=false
```

Notes: the chart places resources in `namespace.name`, not the Helm release namespace, so set both. The installer also turns the GPU daemonsets off when no GPU is found and limits the model pull list. Run `install.sh --help` for flags (`--chart`, `--version`, `--values`, `--set`, `--https`, `--namespace`). Air-gapped: [docs/airgapped.md](docs/airgapped.md).

## Documentation

[Install](docs/install.md) · [First steps](docs/first-steps.md) · [Uninstall](docs/uninstall.md) · [Troubleshooting](docs/troubleshooting.md) · [FAQ](docs/faq.md) · [Air-gapped](docs/airgapped.md) · [Components](docs/components.md) · [Console tour](docs/console-tour.md) · [About](docs/about.md) · [Publishing (for the owner)](docs/PUBLISHING.md)

## Built by ZyvorAI Labs

Zynera is built by [ZyvorAI Labs](https://zyvor.dev), a member of the [NVIDIA Inception](https://www.nvidia.com/en-us/startups/) program for startups. Zynera's GPU inventory, scheduling pools and monitoring target NVIDIA GPUs. Membership in the program is not an endorsement or a certification of Zynera by NVIDIA. NVIDIA and the NVIDIA Inception badge are trademarks of NVIDIA Corporation. More: [About](docs/about.md).

## Licence

Source-available under the [Zyvor Production Licence v2.0](LICENSE) (SPDX `LicenseRef-Zyvor-Production-2.0`). Copyright © 2026 Zyvor AI Labs Private Limited.

**Free, with no order** ([Zynera Public Free Use Addendum](FREE-USE-ADDENDUM.md)): evaluate on any number of nodes for 60 days (no production use), or run up to 3 nodes, production included. Other use needs a paid Order.
