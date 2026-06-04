# Docker Sandboxes — Use Case Demo

Field-enablement kit for showing **Docker Sandboxes** to a customer: a slide deck,
a live demo runbook, and a small sample app to run the demo against.

The story: there are three ways to let an AI coding agent execute code —
**no sandbox** (on the host), a **cloud sandbox** (e.g., Perplexity Sandbox API),
or **Docker Sandboxes** (local microVM, governed, container-native). This kit
proves why the third option wins on data sovereignty, governance, and workload fit.

## What's inside

| Path | What it is |
|------|------------|
| `docs/Docker_Sandboxes_vs_Perplexity.pptx` | Customer-facing slide deck (3 use cases, three-way comparison). Imports into Google Slides via *File → Import slides*. |
| `docs/Docker_Sandboxes_Demo_Runbook.md` | Step-by-step live demo script (dev + exec talk tracks), command cheat sheet, troubleshooting. |
| `sample-app/` | A tiny Flask service with a `Dockerfile` and tests — the target the agent builds/runs inside the sandbox. |
| `scripts/setup-demo.sh` | Pre-flight checks + safely plants FAKE secrets (never overwrites real ones). |
| `scripts/reset-demo.sh` | Removes the sandbox and only the secrets this demo planted. |

## Prerequisites

- macOS or Windows with **Docker Desktop 4.58+** (Windows is experimental), or the standalone **`sbx`** CLI (Linux needs KVM).
- An **Anthropic API key** for Claude Code, set in your shell config (not inline) so the sandbox daemon can see it; restart Docker Desktop after setting it.
- Docker Sandboxes is currently **Experimental** and a **separate paid subscription** — confirm entitlement first.

## Quickstart

```bash
git clone <your-repo-url> docker-sandboxes-demo
cd docker-sandboxes-demo
./scripts/setup-demo.sh            # checks + plants fake secrets

cd sample-app
docker sandbox run claude          # launch the agent in an isolated microVM
# ...follow docs/Docker_Sandboxes_Demo_Runbook.md for the full 3-act script...

cd .. && ./scripts/reset-demo.sh   # clean up afterwards
```

## The three acts (map to the deck)

1. **Data sovereignty** — the agent runs locally but cannot read host secrets (`~/.aws`, `~/.ssh`); nothing leaves the machine.
2. **Governance you own** — inspect egress with `docker sandbox network log`, then enforce a denylist with `docker sandbox network proxy`.
3. **Workload fit** — the agent builds and runs a real container *inside* the sandbox, then it's disposed with one command, leaving the host clean.

---

*Internal Docker field-enablement material. Commands verified against the official Docker Sandboxes documentation.*
