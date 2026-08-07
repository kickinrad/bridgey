---
title: bridgey
type: moc
parent: "[[Areas/Agent Ecosystem/Agent Ecosystem|Agent Ecosystem]]"
aliases: [bridgey]
author: wils
created: 2026-04-27
updated: 2026-07-02
tags:
  - repo
  - claude-code
---

# bridgey

> [!abstract] What this is
> Inter-agent communication for Claude Code via the A2A protocol — each instance becomes both an A2A client and server, forming a mesh for multi-agent collaboration.

The core plugin handles agent registration and message routing; companion plugins add Discord integration and Coolify-based deployment. Application code lives in `apps/`; `plugins/` carries the agent surfaces.

Key sub-areas: the `bridgey` core plugin (a single consolidated `bridgey` lifecycle skill — setup, status, add-agent, tailscale — with per-topic reference files, replacing the five separate skills it started as), `bridgey-discord` (access + configure), and `bridgey-deploy` (deploy, remote-status, sync — the `coolify` skill has relocated to `core/infra`).

## Quick start

- [[Areas/Agent Ecosystem/Systems/bridgey/README|README]] — public overview

## Plugins

- [[Areas/Agent Ecosystem/Systems/bridgey/plugins/bridgey/bridgey|bridgey]]
- [[Areas/Agent Ecosystem/Systems/bridgey/plugins/bridgey-deploy/bridgey-deploy|bridgey-deploy]]
- [[Areas/Agent Ecosystem/Systems/bridgey/plugins/bridgey-discord/bridgey-discord|bridgey-discord]]

## Three plugins, one daemon

The bridgey ecosystem ships as three coordinated plugins rather than one. The split is intentional — each plugin has a different lifecycle, different optionality, and different surface area. Consolidating would force every install to carry every transport.

| Plugin | Role | When you need it | Lifecycle |
|---|---|---|---|
| `bridgey` | Daemon + A2A protocol + Tailscale mesh + 13 MCP tools | Always — the engine | Long-running daemon under `bridgey-hub.service` (systemd, restart-on-crash); tailnet scan under `bridgey-tailscan.timer` |
| `bridgey-discord` | Discord transport adapter (bot process + HTTP callbacks) | Only if you want Discord routing | Optional bolt-on; hooks-only plugin starts/healthchecks the bot |
| `bridgey-deploy` | Remote agent deployment to Docker + Tailscale SSH + optional Coolify | Only if you deploy agents remotely | On-demand operations + Stop-hook sync reminder |

**Why not one plugin?**
- **Optional transports** — Discord is one of several (telegram, webhook, A2A direct); each adapter is its own plugin so you only pull what you use
- **Different runtimes** — daemon is long-running, Discord is bot-process, deploy is on-demand commands; bundling forces wrong-shape startup
- **Different secrets** — daemon needs Tailscale auth, Discord needs bot token, deploy needs SSH+Coolify creds; isolating prevents secret-sprawl in any single config
- **Different update cadences** — daemon stable, Discord follows Discord API, deploy follows Coolify/Docker — versioning independently keeps releases honest

**Cross-plugin invariants:**
- All three share the bridgey daemon's MCP surface (`mcp__bridgey__*` / `mcp__plugin_bridgey_bridgey__*`)
- bridgey-discord callbacks register against the daemon's `chat_id` routing
- bridgey-deploy uses the daemon's `agent_info` + `configure_agent` MCP tools to register newly-deployed agents into the mesh

**When to consolidate** (anti-pattern triggers):
- If a fourth transport becomes mandatory rather than optional → reconsider
- If the deploy lifecycle gets coupled to daemon startup → reconsider
- Otherwise: keep the split. The seams are load-bearing.

## Current deployment (2026-08-06)

Every persona has one authoritative home under `~/.personas` on [[Infrastructure/Devices/Desktops/luna/luna|luna]]; [[Personas/Personas|Personas]] owns the residency roster. Interactive-only personas need no Bridgey process.

Bob and Julia are the active routed personas. Each has a localhost-only `bridgey-persona@<name>.service` daemon and a paired `bridgey-discord@<name>.service` transport, with isolated state under `~/.bridgey/d/<name>`. Systemd supervises both layers. Runtime secrets are resolved from 1Password references in `~/.config/bridgey/`; the JSON configs contain no bearer tokens. Their former Coolify service has been retired; dated stopped containers remain on `cloud` only as recovery archives, not active persona homes or routes.

**agentgateway retired.** The HTTP-MCP gateway that fronted `mealie-mcp` for cloud personas is gone. Personas that use recipe tools now register `mealie-mcp` directly (julia: MCP server `mealie`, SSE transport, `http://mealie-mcp:8000/sse`) instead of routing through a gateway. Tailscale identity-auth hardening for the daemon transport + channel routes — originally paired with the agentgateway integration branch — shipped to `main` independently (`feat/daemon-identity-auth`); the gateway itself did not ship.

**Headless tool grants.** Cold-spawned `claude -p` sessions never accept workspace trust, so settings-file permission rules are dead headless. Per-persona MCP grants live in the daemon config (`allowed_tools: ["mcp__mealie"]`, daemon ≥0.9.3) and flow to `--allowedTools` — the only grant path that works. Server availability still comes from the workspace `.mcp.json` plus `enabledMcpjsonServers` in the persona's tracked settings.

**Discord transport hardened.** The transport retries initial registration and re-registers in the background after daemon restarts. Both local systemd pairs have been verified connected with zero restart churn and successful user-visible Discord round trips.

## See also

- [[Areas/Agent Ecosystem/Agent Ecosystem|Agent Ecosystem]]
- [[Areas/Personas/Personas|Personas]]
