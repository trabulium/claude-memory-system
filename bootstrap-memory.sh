#!/bin/bash
# Bootstrap Claude memory system on a new machine
# Usage: curl -sL [url] | bash
# Or: bash bootstrap-memory.sh

set -e

CLAUDE_DIR="$HOME/.claude"
MEMORY_DIR="$CLAUDE_DIR/memory"
SKILLS_DIR="$CLAUDE_DIR/skills/memory"

echo "Setting up Claude memory system..."

# Create directory structure
mkdir -p "$MEMORY_DIR/warm"
mkdir -p "$MEMORY_DIR/cold"
mkdir -p "$SKILLS_DIR"

# Create HOT memory template (only if doesn't exist - never overwrite user's memory!)
if [ ! -f "$MEMORY_DIR/hot.md" ]; then
cat > "$MEMORY_DIR/hot.md" << 'EOF'
# Current Focus

## This Week
-

## Active Reminders
<!-- Add reminders with timestamps: - Item <!-- added:YYYY-MM-DD --> -->

## Quick Context
-
EOF
  echo "Created hot.md template"
else
  echo "hot.md exists, preserving existing memory"
fi

# Create keyword index (only if doesn't exist)
if [ ! -f "$MEMORY_DIR/index.json" ]; then
cat > "$MEMORY_DIR/index.json" << 'EOF'
{
  "example": "warm/example.md"
}
EOF
  echo "Created index.json template"
else
  echo "index.json exists, preserving existing keywords"
fi

# Create WARM templates (only if doesn't exist)
if [ ! -f "$MEMORY_DIR/warm/projects.md" ]; then
cat > "$MEMORY_DIR/warm/projects.md" << 'EOF'
# Projects

## Active
-

## On Hold
-
EOF
  echo "Created warm/projects.md template"
else
  echo "warm/projects.md exists, skipping"
fi

# Create memory skill (only if doesn't exist or user wants to update)
if [ ! -f "$SKILLS_DIR/SKILL.md" ]; then
cat > "$SKILLS_DIR/SKILL.md" << 'EOF'
---
name: memory
description: Use at session start to load context, or when user says /memory, /remember, or asks about remembering something
---

# Memory System

A tiered memory system for maintaining context across sessions.

## Session Start Behavior

**ALWAYS at session start:** Read and internalize the HOT memory files:

1. Global: `~/.claude/memory/hot.md`
2. Project: `.claude/memory/hot.md` (if exists in current project)

Present a brief summary: *"Loaded context: [1-2 line summary of current focus]"*

## Keyword-Triggered WARM Loading

When processing user messages, scan for keywords defined in `~/.claude/memory/index.json`.

If keywords match, silently load the relevant WARM file(s) from `~/.claude/memory/warm/`.

**Cap at 3,000 tokens** - if multiple files match, prioritize by relevance.

## Commands

### `/memory` or `/memory show`
Display current HOT memory (global + project).

### `/memory add <text>`
Add item to HOT memory with timestamp:
```markdown
- <text> <!-- added:YYYY-MM-DD -->
```

### `/memory warm <topic> <text>`
Add to specific WARM file (`~/.claude/memory/warm/<topic>.md`).

### `/memory search <query>`
Search COLD archives (`~/.claude/memory/cold/`) using grep.

### `/memory tidy`
Review HOT memory for stale items (>7 days old). Suggest moves to WARM.

### `/memory tidy --auto`
Automatically move:
- HOT items >7 days → WARM (to `warm/archived-hot.md`)
- WARM items >30 days → COLD

### `/memory forget <item>`
Remove specified item from memory. Search across tiers.

### `/memory checkpoint`
Save current working state before context compression.

## Pre-Compression Checkpointing

**Text > Brain** - External memory survives context compression, working memory doesn't.

### When to Checkpoint

Proactively save state to HOT memory when you notice:
- Long session with many tool calls
- Complex multi-file changes in progress
- User mentions context/tokens getting high
- Before doing something that might trigger compaction

### What to Checkpoint

Write to HOT memory (global or project):
1. **Problem being solved** - The root issue or goal (why this work matters)
2. **Current task** - What you're actively working on to solve it
3. **Decisions + rationale** - What you chose AND why (alternatives rejected, constraints, tradeoffs)
4. **Pending items** - What's left to do
5. **Context needed** - Any state that would be lost

**Key principle: Capture the WHY, not just the WHAT.**
- Bad: `cache: redis`
- Good: `Redis for cache - page loads were 3s due to DB hits, needed TTL for session expiry`

### Checkpoint Template

```markdown
## Checkpoint <!-- added:YYYY-MM-DD HH:MM -->
- Problem: [why this work matters]
- Working on: [current task]
- Decided: [what] because [why - alternatives, constraints]
- Pending: [remaining items]
- Context: [important state]
```

## Token Limits

- Global HOT: ~900 tokens
- Project HOT: ~600 tokens
- WARM per-file: ~1,500 tokens
- WARM max loaded per session: ~3,000 tokens

## Timestamp Format

Items use HTML comments for timestamps:
```markdown
- Follow up with John <!-- added:2025-01-27 -->
```
EOF
  echo "Created memory skill"
else
  echo "SKILL.md exists, preserving (delete manually to update)"
fi

# Create/update CLAUDE.md
CLAUDE_MD="$CLAUDE_DIR/CLAUDE.md"
MEMORY_SECTION='## Memory System

At the start of each session, load context from the memory system:

1. Read `~/.claude/memory/hot.md` (global HOT memory)
2. Read `.claude/memory/hot.md` if it exists (project HOT memory)
3. Briefly acknowledge: "Loaded context: [summary]"

When user messages contain keywords from `~/.claude/memory/index.json`, silently load relevant WARM files from `~/.claude/memory/warm/`.

Use the `/memory` skill for memory commands.

### Pre-Compression Checkpointing

**Proactively checkpoint state before context compression wipes memory.**

When you notice a long session or complex multi-step work:
1. **Problem being solved** - The root issue (why this work matters)
2. **Current task** - What you'\''re doing to solve it
3. **Decisions + WHY** - What you chose and why (alternatives rejected, constraints)
4. **Pending items** - What'\''s left to do
5. **Update HOT memory** - Write checkpoint before compression hits

**Principle:** `Redis for cache` is useless. `Redis for cache - page loads were 3s due to DB hits, needed TTL for session expiry` survives context loss.

'

if [ ! -f "$CLAUDE_MD" ]; then
  # No CLAUDE.md - create with memory section + defaults
  echo "# Global Instructions" > "$CLAUDE_MD"
  echo "" >> "$CLAUDE_MD"
  echo "$MEMORY_SECTION" >> "$CLAUDE_MD"
  cat >> "$CLAUDE_MD" << 'EOF'
## Preferences

- Concise responses, no fluff
- Practical solutions over theoretical
- Ask clarifying questions when requirements are ambiguous
EOF
  echo "Created $CLAUDE_MD"
elif grep -q "## Memory System" "$CLAUDE_MD"; then
  echo "CLAUDE.md already has Memory System section, skipping"
else
  # Prepend memory section to existing CLAUDE.md
  TEMP_FILE=$(mktemp)
  echo "$MEMORY_SECTION" > "$TEMP_FILE"
  cat "$CLAUDE_MD" >> "$TEMP_FILE"
  mv "$TEMP_FILE" "$CLAUDE_MD"
  echo "Prepended Memory System section to existing $CLAUDE_MD"
fi

echo ""
echo "Memory system installed:"
echo "  $MEMORY_DIR/hot.md      - Always loaded"
echo "  $MEMORY_DIR/warm/       - Keyword-triggered"
echo "  $MEMORY_DIR/cold/       - Archives"
echo "  $SKILLS_DIR/SKILL.md    - Memory skill"
echo "  $CLAUDE_MD              - Global instructions"
echo ""
echo "Next: Edit hot.md with your current focus"
