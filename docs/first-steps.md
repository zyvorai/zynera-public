# First steps

You have installed Zynera and you have the web address and your access key. This page walks you through the first
ten minutes. No technical background needed.

## Sign in

1. Open the address the installer printed in your web browser.
2. On the sign-in page choose **Advanced: API key**.
3. Paste your access key and sign in. To see the key, run `sudo cat /etc/zynera/credentials` on the server.

Keep the key private. Anyone who has it can sign in as the administrator.

## Look around

The console is organised in sections such as the Command Center (an overview), AI Platform, Kubernetes, security and
cost pages. Use the search or command palette to jump to a page by name.

On a try-out server without a GPU, GPU pages will be mostly empty. That is expected.

## Chat with the built-in assistant

1. Open **AI Platform**, then **Chat**.
2. Type a question and send it.

The first answer can take a few minutes: the small AI model is still downloading in the background. After that,
answers come from the model running on your own server, on the CPU, so they are slower and simpler than a big hosted
model. Nothing is sent to an outside AI service unless you configure one.

## Ask Zyra about the cluster

Zyra is the operations assistant. Ask it something like "which pods are not running?". It answers from your cluster.
If it suggests a change, nothing is applied until someone approves it.

## Try chat with your own documents

In the chat, attach a PDF, Word or Markdown file and ask a question about it. This uses the bundled search store and
an embedding model, both installed by default.

## Make it yours

- Change the access key later by installing again with your own values; see [Install](install.md#options).
- Want HTTPS? Re-run the installer with `--https` (self-signed, so the browser warns).
- Want to remove it? See [Uninstall](uninstall.md).

## If something looks wrong

See [Troubleshooting](troubleshooting.md). The most common cause is a page that is still starting; wait a minute and
refresh.

This is a preview. Some features need GPU machines or extra setup, and not all have been verified on a clean
try-out install.
