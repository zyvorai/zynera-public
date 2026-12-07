# Uninstall

Remove Zynera and everything it stored (settings, chat history, downloaded models):

```sh
curl -fsSL https://zyvorai.github.io/zynera-public/install.sh | sudo sh -s -- --uninstall --yes
```

Without `--yes` the installer asks first when you run it from a terminal. When the script is piped into `sh` there is
no terminal to ask on, so it stops and changes nothing; add `--yes` to confirm.

This removes the Helm release `zynera` and the namespace `zynera`, and deletes the saved sign-in file and values file
in `/etc/zynera`.

## Also remove the cluster

If the installer set up the k3s cluster for you, you can remove that too:

```sh
curl -fsSL https://zyvorai.github.io/zynera-public/install.sh | sudo sh -s -- --uninstall --yes --remove-k3s
```

The installer only removes k3s if it created it (it leaves a marker file at `/etc/zynera/installed-k3s`). A cluster
that was already there is never touched. Helm, if the installer downloaded it, stays at `/usr/local/bin/helm`; delete
it yourself if you do not want it.

## Other namespace

If you installed with `--namespace NAME`, pass the same option to `--uninstall`.
