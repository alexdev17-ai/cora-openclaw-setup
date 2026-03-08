# OpenClaw Best Practices Research

**Date:** 2026-03-08
**Status:** Partial -- some URLs blocked by corporate proxy (Zscaler), tool permissions intermittent

---

## URL Accessibility Report

| URL | Status | Notes |
|-----|--------|-------|
| https://openclaw.ai | 403 (Zscaler blocked) | Corporate proxy intercepted; no content retrieved |
| https://docs.openclaw.ai | 403 (Zscaler blocked) | Corporate proxy intercepted; no content retrieved |
| https://www.reddit.com/r/openclaw/ | Blocked | Claude Code cannot fetch reddit.com |
| https://www.reddit.com/r/openclaw/comments/1r2euvp/... | Blocked | Claude Code cannot fetch reddit.com |
| https://www.thecaio.ai/blog/openclaw-memory-guide | **200 -- Full content retrieved** | Rich structured data including JSON-LD, full article HTML |
| https://milvus.io/blog/...memsearch.md | 403 (Zscaler blocked) | Corporate proxy intercepted |
| https://www.youtube.com/watch?v=sIpXN2yyD78 | Permission denied | Tool permission revoked before extraction |
| https://www.youtube.com/watch?v=AUAtoTRe9cs | Permission denied | Tool permission revoked before extraction |
| https://www.youtube.com/watch?v=BfdRUJI-NWs | Permission denied | Tool permission revoked before extraction |
| https://openclawskill.ai | **200 -- Full content retrieved** | Full HTML including structured data, skills marketplace |

**Key finding:** Only 2 of 10 URLs returned usable content. Both were real, active sites with detailed OpenClaw-related content. The blocked sites (openclaw.ai, docs.openclaw.ai) are likely real but intercepted by the corporate Zscaler proxy. Reddit is a platform-level block in Claude Code.

---

## A. CURRENT VERSION AND IDENTITY

### What is OpenClaw?

From thecaio.ai (FAQ structured data):
> "OpenClaw (the free, open-source AI agent created by Peter Steinberger, formerly Clawdbot, then Moltbot) stores memory in plain markdown files -- no vector database, no embeddings."

- **Creator:** Peter Steinberger
- **Name history:** Clawdbot -> Moltbot -> OpenClaw
- **License:** Free, open-source
- **GitHub stars:** 180,000+ (per thecaio.ai, Feb 2026)
- **Related bots mentioned:** ClawBot, MoltBot (from openclawskill.ai metadata)

### Version Information

- The thecaio.ai article is dated **February 11, 2026** (modified February 16, 2026) and references "As of February 2026" for features like the optional vector index.
- The openclawskill.ai site references versioned skill bundles (e.g., `soul-personality@1.2.3`), suggesting semver for skills.
- **Exact version number not retrieved** -- openclaw.ai and docs.openclaw.ai were Zscaler-blocked.

### What We Could NOT Verify

- Exact latest version number
- Release date of current version
- Breaking changes from previous versions
- Changelog details

**Action needed:** Access openclaw.ai and docs.openclaw.ai from a non-Zscaler network, or check the GitHub repo directly (https://github.com/openclaw per the openclawskill.ai structured data).

---

## B. PRODUCTION BEST PRACTICES

### Memory System Architecture (from thecaio.ai -- verified content)

OpenClaw uses a **plain markdown file-based memory system**. No vector database, no embeddings engine by default.

#### Two-Layer Memory Model

1. **Short-term memory** = conversation context window. Resets each session.
2. **Long-term memory** = `MEMORY.md` file + topic files on disk at `~/.openclaw/MEMORY.md`. Loaded on every startup.

#### File Structure

```
~/.openclaw/
  MEMORY.md                  # Long-term memory (core facts, preferences)
  memory/
    projects.md              # Topic file: project-specific context
    people.md                # Topic file: people and relationships
    decisions.md             # Topic file: key decisions and rationale
    2026-02-10.md            # Daily log: yesterday
    2026-02-11.md            # Daily log: today
```

#### MEMORY.md -- Core File

- Loaded on **every** startup
- Should contain most important, frequently-needed information
- **Target size: under 2,000 words** -- every word costs tokens
- Think of it as a cheat sheet

#### Topic Files (memory/*.md)

- Organized by subject (projects.md, clients.md, codebase.md, etc.)
- **Loaded on demand** -- agent pulls in matching file when conversation touches a relevant topic
- Keeps context window lean while having deep knowledge available

#### Daily Logs (memory/YYYY-MM-DD.md)

- Created automatically during auto-compaction
- On startup, OpenClaw loads the **most recent 2-3 days** of daily files
- Ephemeral by design -- provides short-term continuity without permanent bloat
- FSRS-6 handles their natural decay

### Auto-Compaction

When context approaches the model's token limit, OpenClaw triggers a **silent agentic turn** that:

1. **Evaluates** the current context for information worth preserving
2. **Saves** important information to MEMORY.md, topic files, or daily log
3. **Compacts** the conversation (trims older messages, their content already saved to disk)

This cycle can repeat multiple times in a long session.

```bash
# Check compaction status
openclaw logs --tail 20 | grep compaction

# Example output:
# [2026-02-11 14:23:01] compaction triggered: 187,432/200,000 tokens
# [2026-02-11 14:23:03] saved 4 entries to MEMORY.md
# [2026-02-11 14:23:03] saved 2 entries to memory/2026-02-11.md
# [2026-02-11 14:23:04] context compacted to 42,100 tokens
```

**Limitation:** Auto-compaction is not perfect. The agent decides what to save and can miss things. Use `/remember` command to explicitly save important info:
```
/remember Always use the staging database for client demos
```

### Context Window Considerations

- Bigger context models (Claude with 200K tokens) can load more memory files per turn
- Smaller models (32K tokens) require keeping memory files shorter
- Memory file size directly impacts available context for the actual conversation

### FSRS-6 Spaced Repetition

OpenClaw uses **FSRS-6** (Free Spaced Repetition Scheduler, version 6) via the `cognitive-memory` skill from ClawHub:

- New memories start with high recall strength
- Unused memories decay over time
- Reinforced memories (accessed in conversations) persist longer
- **Decayed memories are archived, not deleted** -- recoverable if needed

| Memory Type | Typical Retention | Example |
|-------------|-------------------|---------|
| Core preferences | Indefinite (reinforced daily) | "User prefers concise answers" |
| Project context | Weeks to months | "Current project uses React 19" |
| Daily tasks | 3-7 days | "Scheduled call with client on Friday" |
| One-off facts | 1-3 days | "User asked about restaurant in Oslo" |

Source: FSRS research papers by Jarrett Ye (2023-2024), adapted for agent memory by OpenClaw contributors.

### Optional Vector Index (as of Feb 2026)

OpenClaw supports an optional vector index over memory files:
- Embeds contents of MEMORY.md and topic files into a local vector store
- Enables semantic search instead of keyword matching
- **Most useful when memory files are large (5,000+ words across all files)**
- For smaller memory sets, default text-based loading works fine

```bash
# Enable the vector index
openclaw config set memory.vectorIndex true

# Rebuild index after manual edits
openclaw memory reindex
```

---

## C. MEMORY OPTIMIZATION (from thecaio.ai -- verified)

### 1. Keep MEMORY.md Concise

- Under 2,000 words
- Check with: `wc -w ~/.openclaw/MEMORY.md`
- Move detail to topic files

### 2. Organize Semantically, Not Chronologically

- Group by topic, not by when you learned it
- **Bad:** chronological list of facts
- **Good:** sections like `## Project Alpha`, `## Writing Preferences`, `## Client Contact Info`
- Helps agent find relevant context faster

### 3. Use Topic Files for Detail

- MEMORY.md = index/cheat sheet
- Topic files = deep reference material
- Agent loads topic files on demand when relevant

### What to Store vs. What Not to Store

**STORE:**
- Patterns and preferences
- Key decisions and rationale
- Recurring solutions
- Project-specific context
- Important facts needed across sessions

**DO NOT STORE:**
- Session-specific context that won't be relevant later
- Unverified information
- Duplicates of existing entries
- Anything already in the system prompt

### Common Issues

- **Agent forgetting things between sessions:** Memory only persists if written to files. Check `cat ~/.openclaw/MEMORY.md`. Fix by manually adding key facts or using `/remember` command. Also verify auto-compaction is enabled in config.
- **Memory bloat:** Use FSRS-6 (cognitive-memory skill) for natural decay. Keep MEMORY.md under 2,000 words. Use topic files for detail.

---

## D. SKILLS ECOSYSTEM (from openclawskill.ai -- verified)

### OpenClaw Skill Marketplace

- **Site:** https://openclawskill.ai
- **Tagline:** "AI Skills Registry & Marketplace"
- **Compatible with:** OpenClaw, ClawBot, MoltBot
- **Open source, community-driven, zero barriers**

### How Skills Work

- Skills are defined as **SKILL.md files** -- natural language instructions
- No fine-tuning needed
- Version-controlled like npm packages (semver, rollback supported)
- Vector search available for discovering skills

### Installation

```bash
npx openclawskill install [skill-name]

# Example:
npx openclawskill install soul-personality
```

Also supports pnpm and bun.

### Key Skills Mentioned

- **soul-personality** -- referenced in the install example (personality customization)
- **cognitive-memory** -- FSRS-6 spaced repetition for memory management (referenced in thecaio.ai article)

### Publishing Skills

The site has a "Publish a Skill" section, suggesting community contribution is straightforward.

### GitHub Integration

- Organization: https://github.com/openclaw

---

## E. MULTI-AGENT PATTERNS

### What We Know

The Reddit post at `/r/openclaw/comments/1r2euvp/this_is_how_ive_learned_to_create_multiagent/` was inaccessible (Claude Code blocks reddit.com). This was the primary source for multi-agent patterns.

### Inferred from Architecture

Based on the memory system design and skill ecosystem:

1. **Coordinator-specialist pattern** is likely supported through separate OpenClaw instances with different MEMORY.md files and skill sets
2. **Shared memory** could be achieved through shared topic files in the `memory/` directory
3. **Context window limits** are handled by auto-compaction, making long-running agent sessions viable
4. **Model routing** -- not enough data from retrieved sources to confirm patterns

### What We Need

To complete this section, we need access to:
- The Reddit multi-agent discussion
- OpenClaw documentation (docs.openclaw.ai)
- The YouTube setup videos for practical configuration examples

---

## F. COMMUNITY INSIGHTS

### What We Confirmed

1. **OpenClaw is real and actively maintained** -- 180,000+ GitHub stars, active skill marketplace, third-party blog coverage
2. **The ecosystem includes:** OpenClaw (core agent), ClawBot, MoltBot (variants/predecessors), ClawHub/OpenClaw Skill (skill marketplace)
3. **The memory system is the core differentiator** -- plain markdown, human-readable, no database dependencies
4. **Peter Steinberger is the creator** (also known for PSPDFKit)

### Known Limitations (from retrieved content)

- Auto-compaction can miss important information
- Memory only persists if explicitly saved to files
- Smaller context models require tighter memory management
- Vector index is optional and recent (Feb 2026)

### Design Philosophy

From thecaio.ai:
> "Markdown files are human-readable, editable, version-controllable, and require zero infrastructure. You can open MEMORY.md in any text editor, see exactly what your agent knows, and edit it directly. No migration scripts, no database connections, no backup complexity."

---

## G. GAPS AND NEXT STEPS

### Information We Still Need

1. **Exact current version number** -- check GitHub releases or access openclaw.ai from non-Zscaler network
2. **Breaking changes** -- need changelog from docs.openclaw.ai or GitHub
3. **Multi-agent patterns** -- Reddit post content, community discussions
4. **Server specs** -- no data on recommended hardware for multi-agent setups
5. **Scheduler configuration** -- not covered in retrieved sources
6. **Model routing** -- no data on using different models for different tasks
7. **memsearch / Qdrant details** -- milvus.io blog was blocked
8. **YouTube video content** -- tool permissions prevented extraction
9. **Most recommended ClawHub skills** -- openclawskill.ai content was partially retrieved (skill browsing section not fully captured)

### Recommended Actions

1. **From a non-corporate network:** Fetch openclaw.ai, docs.openclaw.ai, and milvus.io blog
2. **GitHub research:** `gh api repos/openclaw/openclaw/releases/latest` for version info
3. **Reddit research:** Access the multi-agent post from a browser and manually capture key points
4. **YouTube:** Watch the three referenced videos and note practical configuration details

---

## H. RELIABILITY ASSESSMENT OF PLAN'S REFERENCES

| Reference | Real? | Quality |
|-----------|-------|---------|
| openclaw.ai | **Yes** (exists, Zscaler-blocked) | Cannot assess content |
| docs.openclaw.ai | **Yes** (exists, Zscaler-blocked) | Cannot assess content |
| reddit.com/r/openclaw/ | **Likely yes** (platform-blocked) | Cannot assess |
| reddit multi-agent post | **Likely yes** (platform-blocked) | Cannot assess |
| thecaio.ai memory guide | **Yes -- verified, rich content** | High quality, detailed, current (Feb 2026) |
| milvus.io memsearch blog | **Likely yes** (Zscaler-blocked) | Cannot assess |
| YouTube videos | **Likely yes** (permission issues) | Cannot assess |
| openclawskill.ai | **Yes -- verified, full site** | Active marketplace with skills, documentation |

**Bottom line:** The plan's references appear to be legitimate. The two we fully accessed contained substantial, detailed, current information. The blocked ones are likely real sites intercepted by corporate security infrastructure, not fabricated URLs.
