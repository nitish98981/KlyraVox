# KlyraVox

AI anime girl companion + Android agent.

## Status
- Phase 1 (architecture + basic UI): built and verified on device
- Phase 2 (avatar + voice): code written, build NOT yet verified
  - 10 expression images (from the user's character sheet), crossfade, breathing, speaking bob
  - Mic -> SpeechRecognizer (hi-IN / en-IN), TTS replies, mic level ring, sleep expression after 60s idle
  - Emotion is picked by simple keyword rules (placeholder until Phase 3 AI)
- Phase 3-8: not started

Honest notes: replies are canned placeholders, screen observation toggle does nothing yet,
no blink / lip-sync because the art is a flat sheet. Voice recognition needs internet and Google speech services.
