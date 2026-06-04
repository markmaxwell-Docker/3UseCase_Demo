# Docker Sandboxes — Customer Demo Runbook

**Purpose:** A live, ~20-minute demo that proves the three use cases from the deck — *data sovereignty*, *governance you own*, and *container-native workload fit* — and contrasts Docker Sandboxes against the "no sandbox" status quo.

**Audience:** Mixed dev + exec. Each step has a **DO** (what you type) and a **SAY** split into *Developer* (technical proof) and *Executive* (business so‑what). Run the commands; narrate to the room.

**Verified against** Docker's official Sandboxes docs. Sandboxes is currently **Experimental** and a **separate paid subscription** — confirm the customer (or your demo org) is entitled before relying on it.

---

## Part 0 — Set up *before* the meeting (do NOT do this live)

### Requirements

| Need | Detail |
|------|--------|
| OS + runtime | macOS or Windows with **Docker Desktop 4.58+** (Windows support is experimental). On **Linux**, use the standalone `sbx` CLI and enable **KVM**. |
| Agent auth | An **Anthropic API key** for Claude Code (the example agent). Other agents — Copilot, Codex, Gemini, OpenCode, Kiro — use their own provider auth. |
| Sample repo | A small project **with a `Dockerfile`** (e.g., a tiny Node or Python app + a couple of tests). Put it at `~/demo/sample-app`. |
| Entitlement | Docker Sandboxes paid subscription enabled on the account you sign in with. |

> **Note:** Docker Desktop is *not* required if you use the standalone `sbx` CLI — that's the "runs anywhere, no Desktop" story. This runbook uses the `docker sandbox …` commands (Desktop 4.58+) as the primary path and notes the `sbx` equivalent where it matters.

### One-time install / sign-in

```bash
# macOS (standalone CLI, no Docker Desktop needed)
brew install docker/tap/sbx
sbx login        # opens browser OAuth; prompts you to pick a default network policy

# Windows (standalone CLI)
winget install -h Docker.sbx
sbx login

# Linux (Ubuntu) — needs KVM
curl -fsSL https://get.docker.com | sudo REPO_ONLY=1 sh
sudo apt-get install docker-sbx
sudo usermod -aG kvm $USER && newgrp kvm
sbx login
```

If you're on the Docker Desktop path instead, just install/upgrade to 4.58+ and sign in — the `docker sandbox` command family is built in.

### Set the agent API key so the daemon can see it

The sandbox daemon runs **independently of your shell**, so an inline `export` won't work. Put the key in your shell config, then restart Docker Desktop.

```bash
# add to ~/.zshrc or ~/.bashrc
export ANTHROPIC_API_KEY=sk-ant-api03-xxxxx
# then: source the file AND restart Docker Desktop
```

### Pre-warm and plant demo props

```bash
# 1) First run pulls the microVM template image and is slow — do it now, not live.
cd ~/demo/sample-app
docker sandbox run claude        # let Claude Code start, then quit it
docker sandbox rm claude-sample-app   # reset so the demo starts clean

# 2) Plant FAKE secrets on the host so you can prove the agent can't read them.
mkdir -p ~/.aws ~/.ssh
printf '[default]\naws_access_key_id=AKIA-FAKE-DEMO\naws_secret_access_key=fake/DEMO/key\n' > ~/.aws/credentials
echo "FAKE-PRIVATE-KEY-FOR-DEMO-ONLY" > ~/.ssh/id_rsa_demo
```

> Use throwaway/fake values only. The point is to show isolation, not to expose anything real.

### Know your sandbox name

Docker names the sandbox `claude-<workspace-dir>`. For `~/demo/sample-app` it's **`claude-sample-app`**. Confirm with `docker sandbox ls` if unsure, and substitute your real name everywhere below.

---

## Part 1 — The live demo script

### Opening (30 sec)

**DO:**
```bash
cd ~/demo/sample-app
```
**SAY (Exec):** "Your developers want to let AI agents work autonomously — install packages, refactor, build, run tests — without babysitting every step. The question every security team asks is: *where does that code run, and what can the agent touch?* There are three answers. You're probably living the risky one today."

**SAY (Dev):** "This is a normal project folder on my laptop. Watch what happens when I drop an agent into a sandbox instead of running it straight on my machine."

---

### Act 1 — Data sovereignty (Use Case 1): local, but boxed

**DO — launch the agent in a sandbox:**
```bash
docker sandbox run claude
```
Narrate the first-time microVM spin-up. Claude Code starts attached to this workspace.

**DO — prove isolation from a second terminal:**
```bash
# open a shell inside the running sandbox
docker sandbox exec -it claude-sample-app bash

# inside the sandbox:
ls -la                                   # your project files ARE here (workspace is mounted)
cat ~/.aws/credentials 2>/dev/null || echo "NO host AWS creds in here"
cat ~/.ssh/id_rsa_demo 2>/dev/null || echo "NO host SSH keys in here"
ls /Users/<you>/.aws 2>/dev/null || echo "Host home is NOT mounted"
docker info | head -5                    # this sandbox has its OWN Docker engine
exit
```

**Expected:** Project files are present; the host's `~/.aws`, `~/.ssh`, and home directory are **not** reachable; `docker info` shows a Docker daemon that is *not* your host's.

**SAY (Dev):** "The agent gets the workspace and nothing else. Different kernel, different filesystem, its own Docker daemon — a microVM boundary, not just a container sharing my host. My credentials never entered the box. And when the agent needs an authenticated service, Docker's proxy can inject the credential for it, so the agent uses the service without ever seeing the secret."

**SAY (Exec):** "Nothing left this laptop. No source code shipped to a vendor cloud, no secrets exposed to the agent. That's the difference between 'isolated' and 'isolated *in someone else's cloud*' — and it's the difference between autonomy and an audit finding."

---

### Act 2 — Governance you own (Use Case 2): see it, then lock it down

**DO — show visibility (what did the agent actually reach?):**
```bash
docker sandbox network log
```
Point out you can see every outbound request and whether it was allowed or blocked.

**DO — enforce a policy live (denylist: only what you trust):**
```bash
docker sandbox network proxy claude-sample-app \
  --policy deny \
  --allow-host api.anthropic.com \
  --allow-host "*.npmjs.org" \
  --allow-host "*.pypi.org" \
  --allow-host github.com \
  --allow-host "*.githubusercontent.com"
```
> Keep `api.anthropic.com` allowed or you'll cut off Claude itself. Changes take effect immediately and persist across restarts.

**DO — prove the policy bites:**
```bash
docker sandbox exec -it claude-sample-app bash
curl -sS -o /dev/null -w "%{http_code}\n" https://github.com   # allowed → succeeds
curl -sS https://example.com || echo "BLOCKED by policy"        # not on the list → blocked
exit
```

**Expected:** GitHub works; the off-policy host is blocked. Private networks, localhost, and cloud-metadata IPs (e.g. `169.254.x.x`) are blocked by default even in allow mode.

**SAY (Dev):** "Two modes: allowlist (open, block specifics) or denylist (closed, allow specifics). Raw TCP/UDP is blocked entirely — everything goes through an HTTP/HTTPS filtering proxy. I just told this agent it may talk to our package registries, GitHub, and the model API, and nothing else."

**SAY (Exec):** "This is the part that matters at scale. A developer sets this per machine — but the same rules can be pushed centrally from the Docker Admin Console so every developer runs under one policy, and security can audit it. That's governance you *own*, versus a cloud vendor's per-session controls, versus the status quo: nothing." *(If you have org admin, switch to the Admin Console tab here and show centrally managed network/filesystem policy.)*

---

### Act 3 — Container-native & disposable (Use Case 3): the whole dev loop

**DO — have the agent (or you) build and run inside the sandbox:**

Ask Claude Code in the agent window:
> "Build the Docker image for this project and run the test suite."

…or do it by hand to keep it deterministic:
```bash
docker sandbox exec -it claude-sample-app bash
docker build -t demo-app .      # builds INSIDE the sandbox's own Docker engine
docker run --rm demo-app        # runs the container; no host socket mounted
exit
```

**DO — show the host stayed clean:**
```bash
docker ps                 # the sandbox does NOT appear here — it's a microVM, not a container
docker sandbox ls         # but it shows up here, with status + workspace path
```

**DO — dispose:**
```bash
docker sandbox rm claude-sample-app
ls ~/demo/sample-app      # your real files are still here — only the sandbox was destroyed
```

**SAY (Dev):** "This isn't 'run a Python snippet.' It's a real Docker engine in the sandbox — build images, spin up services, run integration tests, then throw the entire environment away. And it's agent-agnostic: same command with `copilot`, `codex`, `gemini`, or `kiro`."

**SAY (Exec):** "The agent did the whole job — build, run, test — safely, then we deleted it with one command and the laptop is pristine. A cloud sandbox can't build your containers; no sandbox does it by trashing the developer's machine. Docker does the real work *and* cleans up after itself."

---

### Close (1 min) — the three-way payoff

**SAY:** "You just watched an agent run fully autonomously and it **could not** read our AWS or SSH keys, **could not** call anything off-policy, and **could not** leave a mess on the machine — and none of our code left the building. That's Docker Sandboxes. The cloud option gives up residency and only runs scripting languages. No sandbox gives up everything. One scoped pilot on one team's repo and you'll see it on your own code."

---

## Part 2 — Quick command reference (cheat sheet)

| Action | Command |
|--------|---------|
| Run an agent in a sandbox | `docker sandbox run claude [PATH]` |
| Mount extra workspace (read-only) | `docker sandbox run claude ~/proj ~/docs:ro` |
| List sandboxes | `docker sandbox ls` |
| Shell into a sandbox | `docker sandbox exec -it <name> bash` |
| See network activity | `docker sandbox network log` |
| Lock down egress (denylist) | `docker sandbox network proxy <name> --policy deny --allow-host …` |
| Block internal nets (allowlist) | `docker sandbox network proxy <name> --policy allow --block-cidr 10.0.0.0/8 …` |
| Remove a sandbox | `docker sandbox rm <name>` |
| Reset to clean state | `docker sandbox rm <name>` then `docker sandbox run claude` |

`sbx` standalone equivalents mirror these (`sbx run`, `sbx ls`, `sbx login`, `sbx policy …`).

---

## Part 3 — Troubleshooting (so nothing stalls live)

| Symptom | Fix |
|---------|-----|
| `sbx` / `docker sandbox` not found right after install | Open a **new terminal** window and retry. |
| Sandbox won't start on Linux | KVM missing: `sudo usermod -aG kvm $USER && newgrp kvm` (log out/in if needed). |
| Agent can't authenticate / no API key | Key must be in `~/.zshrc`/`~/.bashrc` **and** Docker Desktop restarted — the daemon doesn't see inline exports. |
| First run is painfully slow | Expected — it's pulling the microVM template. **Pre-warm before the meeting** (Part 0). |
| Claude stops working after a denylist policy | You didn't allow `api.anthropic.com`. Re-add it to `--allow-host`. |
| Sandbox missing from `docker ps` | By design — it's a microVM. Use `docker sandbox ls`. |
| Windows won't start a sandbox | Enable Windows Hypervisor Platform: `Enable-WindowsOptionalFeature -Online -FeatureName HypervisorPlatform -All`, then reboot. |

---

## Part 4 — 5-minute lightning version (exec-only room)

1. `docker sandbox run claude` — "agent is now boxed in a microVM."
2. `docker sandbox exec -it claude-sample-app bash` → `cat ~/.aws/credentials || echo "can't see it"` — **data sovereignty.**
3. `docker sandbox network log` — **governance/visibility you own.**
4. `docker sandbox rm claude-sample-app` then `ls` the project — **disposable, host untouched.**

Skip the policy edit and the in-sandbox build; the four commands above land all three use cases.
