---
name: minecraft-fabric-mod
description: Use whenever the user asks to build, scaffold, create, or update a Minecraft
  Java Edition mod using Fabric (Gradle, Fabric Loom, Fabric API, Yarn mappings).
---

# minecraft-fabric-mod

# Minecraft Fabric Mod Builder
## Core principle: never guess versions

## Do

- `https://meta.fabricmc.net/v2/versions/loader`: loader versions (JSON)
- `https://meta.fabricmc.net/v2/versions/yarn/<MC_VERSION>`: mappings for a specific MC version (JSON)
- `https://meta.fabricmc.net/v2/versions/game`: all MC versions Fabric supports (JSON)
- `https://docs.fabricmc.net/develop/loom/`: Loom plugin behavior/config

## Don't

- Do not fix from memory or guess; open versioned docs for errors.

## References

See `references/minecraft-fabric-mod.md` for the full guide, examples, and tables.
