# FYN-X Historical Milestones and Key Changes

This file consolidates the major features, improvements, bug fixes, and implementation details from previous development sessions. It serves as a reference for future developers and agents. For the most up-to-date state, refer to the code, README, and git history.

## Core Memory System (RAG-based Personal Companion)
- Personal conversation memory storage with JSON persistence.
- Tag-based memory retrieval (names, activities, topics, temporal markers).
- Conversation session management with automatic summarization.
- Privacy-first: memories only saved for known speakers (user must introduce themselves).
- Automatic name detection during conversation (patterns like "I'm Riley", "My name is Alex").
- Mid-conversation name learning supported.
- Stricter memory storage: only "important" sentences scored and saved (based on names, activities, topics, etc.).
- Name-based filtering for multi-user support.
- Performance benchmarking for modules.

## Bug Fixes and Optimizations
- Name confusion bug ("Master Fynx" instead of "Riley"): Removed hardcoded names from modelfile; added explicit "CRITICAL: SPEAKER IDENTITY" and "CONVERSATION CONTINUITY" sections in the modelfile; model now prioritizes current context over old memories.
- Context amnesia bug: Enhanced prompt structure and modelfile instructions to emphasize recent conversation.
- GPU utilization: Added parameters (num_gpu 999, num_thread 8, num_ctx 8192) to modelfiles; created rebuild script and GPU optimization guide.

## Integrations (Voice, Vision, Edge)
- Local TTS module with multi-engine support (edge-tts recommended for quality, pyttsx3 for offline, gTTS).
- TTS_INTEGRATION.md guide.
- Camera integration: Face detection (OpenCV), face recognition (face_recognition library), face database in data/faces/.
- Microphone/STT integration: Multiple engines (Google, Whisper, Sphinx); push-to-talk and continuous modes.
- Edge compute support: ROS2 nodes, network TTS receiver, Raspberry Pi setup script (in edge-compute/).

## Other Improvements and Experiments
- Automatic name detection and privacy rules (detailed in AUTO_NAME_DETECTION.md history).
- Directory reorganization attempts (previous scripts and plans; this cleanup is the current structure with main/ and edge-compute/ modules).
- Various performance and component tests (test_improvements.py, test_components.py).

For full details on any milestone, see the git commit history or the original session summary files (now consolidated here). Future work should update this file or the main DEVELOPMENT.md / AGENTS.md as needed, rather than creating new top-level .md files.

