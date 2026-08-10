---
name: access
description: Review or change Bridgey Discord sender access, DM policy, pairing, and guild channel gates.
---

# Bridgey Discord Access

Manage the transport gate without changing Discord credentials or unrelated
Bridgey routing.

## Procedure

1. Parse the requested branch: inspect, approve/add sender, remove sender,
   change DM policy, or reconcile a guild channel gate.
2. Read both authorities before mutation:
   - `~/.bridgey/discord/access.json` owns `allowed_senders`.
   - `~/.bridgey/discord.config.json` owns `dm_policy` and `guilds`.
   The runtime schema and gate semantics live in
   `apps/discord-bot/config.ts` and `apps/discord-bot/gate.ts`.
3. Prefer the live pairing elicitation for an unknown DM sender when
   `dm_policy` is `pairing`. A manual allowlist edit requires the exact numeric
   Discord user ID.
4. Preview the smallest JSON change. Preserve every unrelated field and reject
   malformed IDs or an invalid policy outside `pairing`, `allowlist`, and
   `disabled`.
5. After approval, write valid JSON atomically. Keep the state directory mode
   `700` and `access.json` mode `600`.
6. Restart the owning bot only when configuration—not merely
   `allowed_senders`—changed. Verify the resulting gate:
   - an allowed DM sender passes;
   - a removed or denied sender is rejected;
   - guild traffic still requires an opted-in channel and any configured
     mention or sender restriction.

Return the action, affected IDs or policy names, file paths, restart decision,
and gate evidence. Do not return message contents or credentials.
