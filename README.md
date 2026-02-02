# Claude Memory System

A tiered memory system for [Claude Code](https://claude.ai/claude-code) that maintains context across sessions.

## Quick Install

```bash
curl -sL https://raw.githubusercontent.com/trabulium/claude-memory-system/main/bootstrap-memory.sh | bash
```

Or download and run manually:
```bash
wget https://raw.githubusercontent.com/trabulium/claude-memory-system/main/bootstrap-memory.sh
bash bootstrap-memory.sh
```

## What It Creates

```
~/.claude/
├── CLAUDE.md              # Global instructions (prepends if exists)
├── memory/
│   ├── hot.md             # Always loaded (~1,500 tokens)
│   ├── index.json         # Keyword → file mapping
│   ├── warm/              # On-demand reference files
│   └── cold/              # Archives
└── skills/memory/SKILL.md # Memory skill definition
```

## The Three Tiers

| Tier | When Loaded | Token Budget | Use For |
|------|-------------|--------------|---------|
| **HOT** | Every session | ~1,500 | Current focus, active reminders |
| **WARM** | On keyword match | ~3,000/session | Reference info, project details |
| **COLD** | On explicit search | Unlimited | Archives, historical context |

## Pre-Compression Checkpointing

The key insight: **proactively checkpoint before context compression**, not after you've lost memory.

When you notice a long session:
1. **Problem being solved** - Why this work matters
2. **Current task** - What you're doing to solve it
3. **Decisions + WHY** - What you chose and why (not just what)
4. **Pending items** - What's left

```markdown
## Checkpoint <!-- added:2025-01-30 14:30 -->
- Problem: Page loads are 3s due to repeated DB queries
- Working on: Implementing Redis cache layer
- Decided: Redis over Memcached because we need TTL for session expiry
- Pending: Write cache invalidation logic, add monitoring
- Context: Using redis:7 Docker image, config in /etc/redis/
```

**Text > Brain** - External memory survives context compression.

## Commands

- `/memory` - Show current HOT memory
- `/memory add <text>` - Add to HOT memory with timestamp
- `/memory warm <topic> <text>` - Add to WARM file
- `/memory search <query>` - Search COLD archives
- `/memory checkpoint` - Save current working state
- `/memory tidy` - Review stale items

## Safe to Re-run

The script is idempotent - it won't overwrite existing files:
- `hot.md` - Never overwrites (your memory is sacred)
- `index.json` - Skips if exists
- `SKILL.md` - Skips if exists  
- `CLAUDE.md` - Prepends memory section if missing, skips if present

## Credits

Inspired by [Moltbook](https://www.moltbook.com/) discussion on pre-compression checkpointing.

## License

MIT
