---
name: configure
description: Configure or repair the Bridgey Discord transport, including its credential reference, routing, guild access, build, and supervised runtime.
cites:
  - "[[Infrastructure/Security/Credential Management|Credential Management]]"
  - "[[Infrastructure/Security/Using 1Password|Using 1Password]]"
---

# Configure Bridgey Discord

Configure the transport without moving secrets into prompts, files, logs, or
ad-hoc background processes.

## Procedure

1. Read `apps/discord-bot/config.ts` from the owning Bridgey repository. Treat
   its Zod schema as the configuration authority; do not copy a second schema
   into this skill.
2. Inspect `~/.bridgey/discord.config.json`, the intended daemon or persona
   route, the owning supervisor or deployment, and the local `/health` result.
   Report missing state before changing it.
3. For credential work, read [[Infrastructure/Security/Using 1Password|Using
   1Password]]. Never accept a Discord token in the prompt. Store machine
   credentials in the `Automation` vault and inject the referenced value into
   the environment named by `token_env` at the supervisor or deployment
   boundary.
4. Reconcile only the requested configuration:
   - `daemon_url` is the fallback Bridgey daemon.
   - `routes` maps a channel or persona name to a daemon URL and persona.
   - `guilds` owns allowed channels, mention policy, and sender restrictions.
   - `dm_policy` is `pairing`, `allowlist`, or `disabled`.
   - `callback_url` must be reachable by the daemon; container deployments use
     the container hostname rather than localhost.
5. Install dependencies and build explicitly in the source checkout when the
   preflight reports them missing:

   ```bash
   npm install --omit=dev --prefix apps/discord-bot
   npm run build --prefix apps/discord-bot
   ```

   Use the owning systemd or container deployment for persistent execution.
   Run `npm start` in the foreground only for an explicitly requested
   development session.
6. Restart or redeploy only the owning runtime, then verify the dependent
   operation: `/health` succeeds, the transport registers with the intended
   daemon, and one authorized test message reaches its intended persona.

Return changed references and configuration fields, runtime owner, verification
evidence, and any blocked credential or deployment boundary. Never return a
credential value.
