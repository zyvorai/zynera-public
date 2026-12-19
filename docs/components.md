# Components

Zynera is a set of services installed together by one Helm chart. This is the list of container images the private
build publishes, taken from its release inventory. The image reference is `ghcr.io/zyvorai/zynera-<name>:<version>`.

A try-out install does not run all of them. The default try-out runs about 20 services (the console, the API, Zyra, the
guardrails, the model router, the operators and a few supporting services), plus the third-party model server (Ollama)
and vector store (Qdrant). The demo simulators and the WhatsApp gateway are off in a try-out; the chart can turn them on
(`--set coreBankingSim.enabled=true`, `orderSim`, `whatsappGateway`). Some images are for optional features or GPU nodes.

| Image | What it is |
|---|---|
| `ghcr.io/zyvorai/zynera-api-gateway` | REST API and sign-in; the front door for the console and CLI |
| `ghcr.io/zyvorai/zynera-guardrails` | Screens prompts and answers for personal data and prompt injection |
| `ghcr.io/zyvorai/zynera-data-bridge` | Data connector service |
| `ghcr.io/zyvorai/zynera-aether` | Training service |
| `ghcr.io/zyvorai/zynera-reranker` | Re-ranks search results |
| `ghcr.io/zyvorai/zynera-embedding-service` | Turns text into vectors for document search |
| `ghcr.io/zyvorai/zynera-whisper-service` | Speech-to-text |
| `ghcr.io/zyvorai/zynera-mcp-server` | Model Context Protocol server |
| `ghcr.io/zyvorai/zynera-scim-service` | User provisioning (SCIM) for identity providers |
| `ghcr.io/zyvorai/zynera-whatsapp-gateway` | WhatsApp channel gateway |
| `ghcr.io/zyvorai/zynera-order-sim` | Demo simulator (not a real system) |
| `ghcr.io/zyvorai/zynera-core-banking-sim` | Demo simulator (not a real system) |
| `ghcr.io/zyvorai/zynera-fhir-sim` | Demo simulator (not a real system) |
| `ghcr.io/zyvorai/zynera-gov-sim` | Demo simulator (not a real system) |
| `ghcr.io/zyvorai/zynera-plant-sim` | Demo simulator (not a real system) |
| `ghcr.io/zyvorai/zynera-claims-sim` | Demo simulator (not a real system) |
| `ghcr.io/zyvorai/zynera-telco-sim` | Demo simulator (not a real system) |
| `ghcr.io/zyvorai/zynera-rag-ingest` | Loads documents for chat-with-your-documents |
| `ghcr.io/zyvorai/zynera-ui` | The web console |
| `ghcr.io/zyvorai/zynera-intelligence-engine` | Analysis engine behind insights |
| `ghcr.io/zyvorai/zynera-zyra` | Zyra, the AI operations assistant |
| `ghcr.io/zyvorai/zynera-zyra-marketplace-agents` | Specialist agents for Zyra |
| `ghcr.io/zyvorai/zynera-topology-engine` | Builds the cluster topology view |
| `ghcr.io/zyvorai/zynera-model-router` | Routes model requests and falls back between models |
| `ghcr.io/zyvorai/zynera-incident-engine` | Incident handling |
| `ghcr.io/zyvorai/zynera-cuda-manager` | GPU/CUDA management |
| `ghcr.io/zyvorai/zynera-inference-metrics-exporter` | Exports inference metrics |
| `ghcr.io/zyvorai/zynera-ai-operator` | Kubernetes operator |
| `ghcr.io/zyvorai/zynera-gpu-operator` | Kubernetes operator |
| `ghcr.io/zyvorai/zynera-storage-operator` | Kubernetes operator |
| `ghcr.io/zyvorai/zynera-network-operator` | Kubernetes operator |
| `ghcr.io/zyvorai/zynera-quota-operator` | Kubernetes operator |
| `ghcr.io/zyvorai/zynera-network-intelligence` | Network intelligence operator |
| `ghcr.io/zyvorai/zynera-virtualization-operator` | Kubernetes operator |
| `ghcr.io/zyvorai/zynera-gpu-node-agent` | Per-node GPU agent (GPU nodes) |
| `ghcr.io/zyvorai/zynera-checkpoint-agent` | Experimental pod checkpoint agent (off by default) |
| `ghcr.io/zyvorai/zynera-scheduler` | GPU-aware scheduler plugin |

Third-party images used by the chart: `ollama/ollama`, `qdrant/qdrant`, `envoyproxy/envoy` (only with `--https`),
`curlimages/curl` (model pull job), and NVIDIA's device plugin and DCGM exporter on GPU nodes.

Descriptions are short and based on the component names and the product documentation; they are not a feature
specification.

Whether each image is publicly pullable is covered in [PUBLISHING.md](PUBLISHING.md).
