# Troubleshooting

Everything the installer does is written to `/var/log/zynera-install.log`. Start there:

```sh
sudo tail -n 50 /var/log/zynera-install.log
```

Run the check again at any time; it changes nothing:

```sh
curl -fsSL https://zyvorai.github.io/zynera-public/install.sh | sudo sh -s -- --check
```

## "STOP" lines from the check

| Message | What to do |
|---|---|
| Only N GB of memory | Use a server with 16 GB of memory. |
| Only N CPU core(s) | Use a server with at least 4 cores. |
| Only N GB of free disk space | Free space or attach a bigger disk. 30 GB is the minimum. |
| Cannot reach ghcr.io | The server cannot reach the container registry. Check internet access, proxy and firewall (outbound HTTPS). |
| Cannot reach get.k3s.io / get.helm.sh | Allow outbound HTTPS to that host, or install k3s or Helm yourself first. |
| Port 6443 / 10250 is already used | Another program uses a port the new cluster needs. Stop it, or use an existing cluster. |
| Ubuntu or Debian only | Use Ubuntu or Debian, or point `kubectl` at an existing cluster. |
| x86_64 only | The images are built for 64-bit Intel/AMD. |
| This step needs administrator rights | Put `sudo` before `sh`. |

## "cannot download their container image"

Some pods show `ImagePullBackOff` or `ErrImagePull`:

```sh
sudo kubectl -n zynera get pods
sudo kubectl -n zynera describe pod <pod-name> | tail -n 20
```

Two usual causes: the server cannot reach `ghcr.io`, or the Zynera images are not public yet. Anonymous pulls only work
for packages whose visibility is Public; see [PUBLISHING.md](PUBLISHING.md). Fix the cause and run the installer again.

## The installer finished but the page does not load

- The web address uses a port chosen by Kubernetes. Open that port in the server's firewall or cloud security group.
- Check the web console is running: `sudo kubectl -n zynera get pods | grep ui`.
- You are using HTTP. Browsers may refuse some features on plain HTTP; re-run with `--https` (self-signed).

## Sign-in does not work

Use **Advanced: API key**, and paste the key from `sudo cat /etc/zynera/credentials` with no extra spaces. If you
re-ran the installer, the key stays the same.

## Pods keep restarting

Usually the server is short of memory. Check with `free -h` and `sudo kubectl -n zynera get pods`. Zynera's try-out
needs 8 GB at minimum; 16 GB is recommended.

## The first chat answer is very slow or empty

The AI model downloads after the install finishes. Check progress with `sudo kubectl -n zynera get pods`. A completed
`ollama` model-pull job means the model is ready.

## Start clean

Remove and install again: see [Uninstall](uninstall.md), then run the installer.

## Still stuck

Email sales@zyvor.dev with the last 50 lines of `/var/log/zynera-install.log`. Remove anything private first; the
installer never writes your access key to the log.
