# 05 — Messages: typing dots only for replies

**What to build:** Opening the Messages app shows an already-waiting contact message immediately and in full. The three-dot typing bubble only appears when a contact replies to a response the player just sent.

**Blocked by:** None — can start immediately.

**Relevant files:** `scenes/phone_apps/messages_app.gd` (thread render loop, `_skippable_wait`, `_typing_bubble`), `systems/messages.gd` (`typing_seconds`), `data/phone_home.json` (`typing`), `tests/test_messages.gd`.

**Status:** ready-for-agent

- [ ] Unread/pending incoming messages render instantly on open
- [ ] Typing bubble plays only for replies following a player response
- [ ] Existing typing-seconds tests still pass; new test for the instant case
