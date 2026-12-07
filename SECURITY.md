# Security policy

Report vulnerabilities privately to security@zyvor.dev. Please do not open public issues for them.

Include the Zynera chart and image version, how you installed it, and steps to reproduce. This repository contains no
source code; it holds the installer script, the documentation and the project site.

The installer downloads Helm from get.helm.sh and verifies its published SHA-256 checksum before installing it. It
installs k3s with the official k3s installer from get.k3s.io. Read the script before you run it:
[install.sh](install.sh).
