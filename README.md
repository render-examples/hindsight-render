# Hindsight on Render

Deploy [Hindsight](https://github.com/hindsightai/hindsight) to Render with one click. Hindsight is a long-term memory server for AI agents. Agents store conversations and documents in memory banks, and Hindsight extracts facts and entities, links them, and answers questions about them. Agents connect over a REST API, client SDKs, or MCP.

[![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/render-examples/hindsight-render)

## What gets deployed

| Resource | Type | Plan | Purpose |
| --- | --- | --- | --- |
| `hindsight-api` | Web service (image) | Standard | Memory API (REST and MCP) |
| `hindsight` | Web service (Docker) | Starter | Control plane: web UI for browsing memory banks |
| `hindsight-db` | Render Postgres 17 | Basic 1 GB | Memories, entities, and embeddings (pgvector) |

The API runs the official `ghcr.io/vectorize-io/hindsight-api` image unchanged. The control plane runs the official `hindsight-control-plane` image, with a short start script ([`control-plane/render-start.sh`](control-plane/render-start.sh)) that points it at the API over Render's private network.

## Deploy

1. Click **Deploy to Render**.
2. Fill in `HINDSIGHT_API_LLM_API_KEY` with an OpenAI API key. To use another provider, see [Choose an LLM](#choose-an-llm).
3. Click **Deploy Blueprint**. The first deploy takes a few minutes.
4. When both services are live, find the two generated keys in each service's **Environment** tab:
   - `HINDSIGHT_API_TENANT_API_KEY` on `hindsight-api`: the API key your agents use.
   - `HINDSIGHT_CP_ACCESS_KEY` on `hindsight`: the key for the control plane's login page.

> [!NOTE]
> The API starts even if the LLM key is wrong, and logs only a warning. If storing memories fails with an authentication error, check the key, then look for `Connection verified` in the `hindsight-api` logs after the next deploy.

## Connect an agent

Every request needs the API key as `Authorization: Bearer <key>`.

**REST:**

```sh
export HINDSIGHT_URL=https://<your-api-service>.onrender.com
export HINDSIGHT_KEY=<HINDSIGHT_API_TENANT_API_KEY>

curl -X POST "$HINDSIGHT_URL/v1/default/banks/my-bank/memories" \
  -H "Authorization: Bearer $HINDSIGHT_KEY" -H "Content-Type: application/json" \
  -d '{"items":[{"content":"Alice leads the Kestrel team and prefers Rust for firmware."}]}'

curl -X POST "$HINDSIGHT_URL/v1/default/banks/my-bank/reflect" \
  -H "Authorization: Bearer $HINDSIGHT_KEY" -H "Content-Type: application/json" \
  -d '{"query":"Which language should I use for the Kestrel firmware?"}'
```

A bank is created the first time you write to it. Interactive API docs are at `/docs`.

**Python** (`pip install hindsight-client`):

```python
from hindsight_client import Hindsight

client = Hindsight(base_url="https://<your-api-service>.onrender.com", api_key="<key>")
client.retain(bank_id="my-bank", content="Alice prefers Rust for firmware.")
print(client.recall(bank_id="my-bank", query="What does Alice prefer?"))
```

There are also [Node.js, Go, and Rust clients](https://github.com/hindsightai/hindsight/tree/main/hindsight-clients).

**MCP** (for example, Claude Code):

```sh
claude mcp add --transport http hindsight https://<your-api-service>.onrender.com/mcp \
  --header "Authorization: Bearer <key>" \
  --header "X-Bank-Id: my-bank"
```

## Choose an LLM

The LLM extracts facts when you store memories and writes answers for reflect. Embeddings and reranking run inside the API service with models built into the image, so they need no API key.

Set these on `hindsight-api`:

- `HINDSIGHT_API_LLM_PROVIDER`: `openai` (the default here), `anthropic`, `gemini`, `groq`, `deepseek`, and others. See the [upstream configuration docs](https://github.com/hindsightai/hindsight/blob/main/.env.example).
- `HINDSIGHT_API_LLM_API_KEY`: the provider's API key.
- `HINDSIGHT_API_LLM_MODEL` (optional): each provider has a default model.

Hindsight reads these at every startup, so a change takes effect after the service redeploys.

> [!TIP]
> While a deploy is switching over, the old instance keeps running background tasks for a short time. If you're fixing a wrong key, a consolidation task can fail on the old instance during that window. Run it again with `POST /v1/default/banks/<bank>/consolidate`.

## How it works

- **API key required:** upstream runs the API with no authentication. The Blueprint turns on Hindsight's built-in `ApiKeyTenantExtension` and generates the key. The REST API and MCP both require it.
- **Login on the control plane:** upstream's control plane has no login unless you set an access key. The Blueprint generates `HINDSIGHT_CP_ACCESS_KEY`, and the start script refuses to start without one. The control plane reaches the API over Render's private network, using the API key.
- **Public endpoints:** `/health`, `/docs`, `/openapi.json`, and `/metrics` on the API don't need the key. `/metrics` holds only route names, status codes, and timings, with no bank names or memory content.
- **Private addresses blocked for webhooks:** Hindsight refuses to send webhooks to private, loopback, and link-local addresses. API callers can't change the LLM or embedding URLs per bank, so they can't point the server's outbound requests at your private network. Both protections are built into Hindsight. The template doesn't add them.

**Why the Standard plan:** the API uses about 1.5 GB with the embedding and reranker models loaded. The control plane uses about 130 MB, so Starter is enough for it.

## Upgrade

Change the image tag for `hindsight-api` in [`render.yaml`](render.yaml) and for the control plane in [`control-plane/Dockerfile`](control-plane/Dockerfile) to a newer [release](https://github.com/hindsightai/hindsight/releases). Keep the two in step. The API runs database migrations on startup. Migrations can't be undone, so take a [database backup](https://render.com/docs/postgresql-backups) before a major upgrade.

## License

This template is MIT licensed. Hindsight is [MIT licensed](https://github.com/hindsightai/hindsight/blob/main/LICENSE).
