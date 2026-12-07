# Air-gapped installs

The one-command installer needs internet access to `ghcr.io`, `get.k3s.io` and `get.helm.sh`. It cannot install on a
server with no outbound internet.

The private Zynera build includes an offline process: a signed bundle is built on a connected machine (it renders the
chart, pins every image by digest, pulls them and signs the result), carried across, verified and loaded into a private
registry on the disconnected side, then installed from there. Its own documentation says that the scripts were checked
against stand-in registries and a workstation rather than a real disconnected cluster, and that blocking network
egress is a separate setting, not something the bundle does.

That bundle process is not part of this public repository, and it has not been verified by the author of this page. If
you need an air-gapped install, write to [sales@zyvor.dev](mailto:sales@zyvor.dev).

A partial alternative for people who know Kubernetes: mirror the images to your own registry, repackage the chart
with the image repositories pointing there, and install with `--chart <path-or-oci-ref>`. The chart has many image
blocks; check the rendered output with `helm template` to make sure none still point at `ghcr.io`. This route has not
been tested.
