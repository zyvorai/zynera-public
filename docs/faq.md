# FAQ

**Do I need to know Kubernetes?** No. The installer sets up a single-node cluster if you have none. If you have one
(`kubectl get nodes` works), it uses that.

**Do I need a GPU?** No. The try-out runs a small AI model on the CPU. GPU features need nodes with NVIDIA GPUs and
working drivers; the installer detects them but does not install drivers.

**How big a server do I need?** At minimum 8 GB of memory, 2 CPU cores and 30 GB of free disk. 16 GB, 4 cores and 60 GB
are recommended. These are conservative guidelines, not benchmarks.

**Is it ready for production?** No. This is a preview and the installer sets up a single-node try-out profile. Talk to
[sales@zyvor.dev](mailto:sales@zyvor.dev) for production use.

**What does the installer change on my server?** It may install k3s and Helm, creates the namespace `zynera`, writes
`/var/log/zynera-install.log`, and writes `/etc/zynera/credentials` and `/etc/zynera/values.yaml` (both readable only by
root). Read [install.sh](../install.sh) before running it.

**Where is my password?** There is a generated access key rather than a chosen password. It is in
`/etc/zynera/credentials`. The installer never prints it.

**Can I run it without internet?** Not with this installer. See [Air-gapped](airgapped.md).

**Is anything sent to an outside AI service?** Not by default. The assistant uses a model running on your own server.
You can configure outside providers in the product; that is your choice.

**Which models does it use?** The installer asks for `qwen2.5:3b` (chat) and `nomic-embed-text` (document search).
Other models in the product catalog are not pulled by the try-out install, so features that rely on them (for example
some fallback models) may report that a model is missing.

**Can I change the settings?** Yes: `--values FILE` and `--set key=value` pass anything to the Helm chart.

**How do I update?** Run the installer again with the newer `--version`. It upgrades in place and keeps your key.

**What is the licence?** Proprietary, under the Zynera EULA. No open-source licence is granted, and this repository
contains no source code. See [LICENSE](../LICENSE).

**Where do I report a security problem?** security@zyvor.dev. See [SECURITY.md](../SECURITY.md).

**Who builds Zynera?** ZyvorAI Labs Private Limited, a member of NVIDIA Inception. See [About](about.md).

**Does NVIDIA endorse or certify Zynera?** No. Inception membership is a startup program, not a certification. GPU features
target NVIDIA GPUs and need working drivers on your nodes.
