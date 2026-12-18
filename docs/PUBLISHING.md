# Publishing: making the images and the chart public

For the repository owner. The installer in this repository pulls the Zynera chart and images from `ghcr.io/zyvorai`.
Until the steps below are done, the installer sets up Kubernetes and Helm, then fails when the images cannot be downloaded (it says so in plain English).

**Re-checked 2026-12-19:** anonymous access to `ghcr.io/zyvorai/zynera-ui` and `ghcr.io/zyvorai/charts/zynera-core` is still refused.

## State on 2026-12-07 (anonymous checks)

Checked without credentials against the GitHub Container Registry, using a pull token request and then the registry
API. As a control, `ghcr.io/zyvorai/zeus-os-web` returned its tag list (`0.3.0`), so the method works.

| Reference | Result |
|---|---|
| `ghcr.io/zyvorai/zynera-api-gateway:1.0.2-fix` | `DENIED` |
| `ghcr.io/zyvorai/zynera-ui:1.0.2-fix` | `DENIED` |
| the same image under a personal namespace the chart currently defaults to | `DENIED` |
| `ghcr.io/zyvorai/charts/zynera-core` | `DENIED` (not published, or private) |
| `ghcr.io/zyvorai/charts/zynera` | `DENIED` |

An anonymous request cannot tell "private" from "does not exist"; both answer `DENIED`. So: **none of the Zynera
images or the chart is anonymously pullable today**, and this repository does not claim otherwise.

## What exists in the private repository

- `.github/workflows/release-images.yml` builds, scans, signs and pushes `ghcr.io/<owner>/zynera-<name>:<VERSION>` for
  every entry in `scripts/supply-chain/images.json` (37 images). It runs on a version tag (`v*`) or by manual dispatch,
  and the tag defaults to the `VERSION` file (`1.0.2-fix` at the time of writing). The owner is the repository owner,
  lower-cased, so images land in `ghcr.io/zyvorai/`.
- The chart is `helm/zynera-core` (chart name `zynera-core`, version `1.0.1`, requires Kubernetes 1.30 or newer). There
  is no workflow that packages or pushes it.
- Image names to expose: zynera-api-gateway zynera-guardrails zynera-data-bridge zynera-aether zynera-reranker zynera-embedding-service zynera-whisper-service zynera-mcp-server zynera-scim-service zynera-whatsapp-gateway zynera-order-sim zynera-core-banking-sim zynera-fhir-sim zynera-gov-sim zynera-plant-sim zynera-claims-sim zynera-telco-sim zynera-rag-ingest zynera-ui zynera-intelligence-engine zynera-zyra zynera-zyra-marketplace-agents zynera-topology-engine zynera-model-router zynera-incident-engine zynera-cuda-manager zynera-inference-metrics-exporter zynera-ai-operator zynera-gpu-operator zynera-storage-operator zynera-network-operator zynera-quota-operator zynera-network-intelligence zynera-virtualization-operator zynera-gpu-node-agent zynera-checkpoint-agent zynera-scheduler

## Steps

### 1. Publish the images

Run the release workflow in the private repository (push a `v*` tag, or run it manually). Confirm the packages appear
under the organisation's Packages page.

### 2. Set every package to Public

GHCR packages published from a private repository are private by default. Visibility has to be changed in the package
settings; GitHub offers no API for it.

For each package listed above: organisation, Packages, the package, Package settings, Danger Zone, Change visibility,
Public. Public packages can then be pulled without signing in. First check the organisation allows public packages
(organisation Settings, Packages, package visibility).

Make sure nothing private is baked into the images before you do this (a public image can be pulled and unpacked by
anyone).

### 3. Fix the chart's default image names, then publish it

The chart's default values currently point at images that the public cannot pull: 22 image blocks use
`ghcr.io/<personal-namespace>/zynera-<name>` and 9 use a bare `zynera/<name>` (a Docker Hub namespace), for example the simulators,
guardrails and the WhatsApp gateway. Before packaging, rewrite every one of them to
`ghcr.io/zyvorai/zynera-<name>` and make the tags match what the release workflow pushed (the chart pins
`1.0.2-fix`; `zynera-zyra-marketplace-agents` pins `1.0.0`, which will not exist if the release tag is `1.0.2-fix`).
Verify with:

```sh
helm template zynera helm/zynera-core --namespace zynera \
  --set auth.createSecret=true --set auth.apiKey=x --set auth.internalServiceToken=y --set webUi.enabled=true \
  | grep -E '^\s+image:' | sort -u
```

Every Zynera line must read `ghcr.io/zyvorai/zynera-...` with a tag that exists.

Also clean `Chart.yaml` before it goes public: `home`, `sources` and `maintainers` currently reference an older
repository and mailbox, and `icon` references a placeholder URL. Use the public site or leave them out.

Then package and push:

```sh
helm dependency build helm/zynera-core
helm package helm/zynera-core                       # writes zynera-core-1.0.1.tgz
echo "$GHCR_PAT" | helm registry login ghcr.io -u <github-user> --password-stdin   # token with write:packages
helm push zynera-core-1.0.1.tgz oci://ghcr.io/zyvorai/charts
```

This creates `ghcr.io/zyvorai/charts/zynera-core`. Set that package to Public too (step 2). The installer defaults to
`oci://ghcr.io/zyvorai/charts/zynera-core`, version `1.0.1`. If you prefer the shorter `charts/zynera`, rename the
chart in `Chart.yaml` (note `helm/zynera` is a different, older chart) and change the defaults in `install.sh`
(`ZYNERA_CHART`) and the docs.

### 4. Verify anonymously

Do this from a machine that is not signed in to GHCR (or after `docker logout ghcr.io` and `helm registry logout ghcr.io`):

```sh
helm pull oci://ghcr.io/zyvorai/charts/zynera-core --version 1.0.1 --destination /tmp
docker manifest inspect ghcr.io/zyvorai/zynera-api-gateway:1.0.2-fix
```

Both must succeed. Then run the installer on a clean Ubuntu server:

```sh
curl -fsSL https://zyvorai.github.io/zynera-public/install.sh | sudo sh
```

Nobody has done this end to end yet. Until someone does, treat the install path as unverified.

### 5. Publish this repository

1. Review the sanitisation results, then change the repository visibility to Public.
2. Settings, Pages, Source: GitHub Actions. Run the "Deploy site to GitHub Pages" workflow. It copies `install.sh` next
   to the site so the `curl` URL works.
3. Update the "Preview status" table in the README to match reality (images public, chart published, verified install).
4. The repository name `zynera-public` was chosen so the private `zynera` repository does not have to be renamed. It
   can be renamed later; then update the URLs (`zyvorai.github.io/zynera-public`) in `install.sh`, the README, the
   docs and `site/`.
