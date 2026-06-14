# FYN-X: Personal Memory Companion Droid

FYN-X is an AI companion with **personal memory** capabilities, wrapped in a Star Wars protocol droid personality. Rather than recalling Star Wars lore, FYN-X remembers **your conversations, the people you mention, and the topics you discuss**.

## 🌟 Core Concept

FYN-X uses **Retrieval-Augmented Generation (RAG)** to:
1. **Remember conversations** - Every meaningful interaction is stored with context
2. **Retrieve relevant memories** - When you ask a question, FYN-X searches past conversations
3. **Maintain continuity** - FYN-X knows what you've discussed before and who you've mentioned
4. **Recognize faces** *(future)* - Visual identity recognition via camera

## Project Structure (Module View)

The project is organized into self-contained modules so that documentation and development stay close to the relevant code:

- `main/` — The **main compute module** (core FYN-X logic: conversation, memory, tag extraction, STT/TTS, camera integration, etc.).
  - See `main/docs/` for documentation and development artifacts contained within this module (including history of past work and agent guidelines).
- `edge-compute/` — The **edge compute module** (Raspberry Pi / ROS2 deployment, network components, hardware-specific setup).
  - See `edge-compute/docs/` for documentation and development contained within this module.
- `modelfile/` — Dedicated directory for Ollama personality definitions (`.modelfile` files). More will be added over time as new personalities or variants are created.

Other files at the root (if present) are high-level or shared (e.g., top-level setup scripts).

## 🚀 Getting Started / Replication

1. **Install Ollama** (https://ollama.ai).

2. **Create the model** from a file in the `modelfile/` directory:
   ```bash
   ollama create FYN-X -f modelfile/FYN-X.modelfile
   ```

3. **Run the main application** (core logic is under the `main/` module):
   ```bash
   python main/FYNX_run.py
   ```

4. For **edge deployment** (Raspberry Pi, ROS2, etc.), see the `edge-compute/` folder and its contained documentation.

**RealSense cameras on the edge (current):**  
The Pis use Docker containers to publish standard ROS2 topics from plugged-in RealSense cameras (D415 / L515).  
- Full instructions, verification commands, live browser streams, and troubleshooting: `main/docs/setup/CAMERA_SETUP.md`  
- Easy one-command start + health check on a Pi: `cd ~/fynx-edge && ./start_edge.sh` (installed automatically by `FYN-X_Edge_Setup.sh`)  
- From the main computer: run `./start_main.sh` (or `--start-edges`) for cross-edge verification + all viewer URLs.

See the `main/docs/` folder (especially `main/docs/development/`) for detailed guides, history, and agent instructions. See `edge-compute/` (README.md + QUICKSTART.md) for edge-specific information.

## 💬 Usage (Core Memory System)

The main module provides an interactive memory-enhanced conversation system. Key commands during a session:
- `exit` — End and save the conversation to memory (only for known speakers).
- `stats` — Show memory database statistics.
- `search <query>` — Search past conversations.
- `setname <name>` — Manual fallback for speaker identity.

FYN-X automatically detects introductions ("I'm Riley", "My name is Alex") for privacy-first, multi-user memory storage. Only important sentences are saved.

Example flow and more details are in the contained documentation under `main/docs/`.

## 🎭 Personality

FYN-X speaks as a polite, slightly anxious, mildly sassy protocol droid (C-3PO inspired). It stays in-character, references past conversations naturally, and treats Star Wars as real galactic history (in-universe). It remembers *your* stories, not Star Wars trivia.

## 🔮 Roadmap & Future

See the consolidated development history and roadmap inside `main/docs/development/` (and the edge module's docs) for planned features (voice I/O, face recognition, vector embeddings, multi-modal memory, proactive assistance, privacy features, etc.).

## 🛠️ Development & Contributing

- Work on the **main compute** features inside the `main/` folder (code + its `docs/`).
- Work on **edge compute** features inside the `edge-compute/` folder (code + its `docs/`).
- Modelfile changes go in the `modelfile/` directory.
- Update the relevant docs inside the module folder when making changes.
- Use good commit messages. Significant changes should be reflected in the CHANGELOG (if present) and the module's development docs.
- For AI agents: load the root README + the relevant module's `docs/development/AGENTS.md` + the module's code for context. Follow the rules there (update existing docs inside the module; do not create new root-level .md files).

See `main/docs/development/AGENTS.md` for detailed agent/human guidelines for the main module.

## 📝 License

Personal project - use as you wish!

## 🙏 Acknowledgments

- Ollama for local LLM inference
- Star Wars for the droid personality inspiration
- The concept of RAG-enhanced personal assistants

---

*"I am FYN-X, protocol droid and personal archivist."*

