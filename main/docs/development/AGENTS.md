# FYN-X Main Compute Module - Agent & Human Guidelines

This document provides context and rules for working on the **main compute module** (the core FYN-X personal memory droid logic). It is intended for both human developers and future AI agents operating in the FYNX sandbox.

## Project Snapshot (Main Module)
FYN-X is an AI companion droid with personal memory (RAG-based). It remembers conversations, people, and topics using tag extraction, memory retrieval, and local LLM (Ollama with custom modelfile personality inspired by Star Wars protocol droids like C-3PO).

Core components (in main/src/ and main/FYNX_run.py):
- Memory management and persistence (JSON in main/data/).
- Tag extraction and search.
- Conversation sessions with privacy rules (only save for known speakers).
- Automatic name detection and multi-user support.
- Planned/integrated: STT, TTS, camera/face recognition.
- Edge deployment in the sibling `edge-compute/` folder.

Key files:
- main/FYNX_run.py: Main entrypoint.
- main/src/: Modules for memory, tag_extraction, search, stt, tts, camera, etc.
- main/data/: Runtime data (memories.json, etc.).
- modelfile/ (at project root): Ollama personality definitions (FYN-X.modelfile and variants).
- main/docs/development/: This folder and history/.

See the root README.md for high-level overview, architecture, usage examples, personality notes, and replication instructions.

See main/docs/development/history.md for consolidated past milestones (features, bug fixes, integrations from previous sessions).

## Current Structure (Higher-Level View)
The project is organized around two self-contained modules:
- **main/**: The main compute / core AI companion logic (this folder and its docs/).
- **edge-compute/**: Edge device specific code (ROS2, Raspberry Pi setup, network components) and its own docs/ (contained within edge-compute/).

Documentation and development for each should stay contained in its folder. There is also a top-level `modelfile/` directory for all .modelfile variants (Ollama personalities). More will be added over time.

Root has only the README.md (your primary on-ramp) + the module folders + modelfile/.

## How to Work on the Main Module (for Agents and Humans)
1. **Context Loading**: 
   - Start with root README.md.
   - Load this AGENTS.md + main/docs/development/history.md (or DEVELOPMENT.md if present).
   - Explore main/src/ and main/FYNX_run.py for code.
   - For edge work, switch to the edge-compute/ folder and its docs/.

2. **Making Changes**:
   - All work for the main module should happen inside or under the `main/` folder.
   - Update the relevant file(s) in main/docs/ when adding features, fixes, or setup instructions.
   - For significant changes or milestones, add an entry to the top of the CHANGELOG (root or under main/docs/development/).
   - Use good, conventional commit messages that describe the "why" and "what".
   - Do **not** create new .md files at the project root or scatter them. Keep documentation contained in the module's docs/ subfolders.

3. **Documentation Rules (to prevent past clutter)**:
   - Historical or session work: Summarize into the existing history/ files or AGENTS.md / DEVELOPMENT.md. Do not create a new top-level or root .md for every action (this was the source of the previous disorganization with dozens of auto-generated SUMMARY*, IMPROVEMENTS*, BUG_FIXES*, etc. files).
   - Practical guides (setup, integration): Place or update in the appropriate subdir under main/docs/ (or edge-compute/docs/).
   - Agent context: This AGENTS.md and the module's docs/ are the primary source. Keep them up to date so future agents can quickly get productive without sifting noise.
   - When in doubt, update existing docs rather than creating new ones.

4. **Testing and Running**:
   - Tests: main/test_*.py or as documented.
   - Run: From the module or project root as per README (e.g., python main/FYNX_run.py after setting up Ollama model from modelfile/).
   - Edge: See edge-compute/ docs and scripts.

5. **Future Development**:
   - Voice (STT/TTS), face recognition, vector embeddings, multi-user, proactive features, etc., are tracked in the history and DEVELOPMENT files.
   - When implementing, update the relevant docs in this folder and the CHANGELOG.
   - Modelfile changes: Update the appropriate file in the root modelfile/ dir and rebuild as needed.

## Edge Compute Module
Work on edge deployment, ROS2 nodes, Raspberry Pi setup, etc., should be contained in the `edge-compute/` folder and its `docs/` subfolder. See edge-compute/docs/README.md and QUICKSTART.md for details.

## Why This Structure?
Previous development created too many disorganized .md files at the root (auto-generated per session/action), making it hard for new people or agents to get started. This module-contained approach with consolidated history keeps documentation present and useful for long-term development by both humans and agents, while keeping the root clean and the docs easy to maintain alongside commits.

*Last updated as part of the documentation cleanup (see git history for the specific commit).*

