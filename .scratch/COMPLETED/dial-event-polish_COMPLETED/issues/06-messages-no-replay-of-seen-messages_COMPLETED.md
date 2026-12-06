# 06 — Messages: a seen message never replays

**What to build:** Once a message has appeared in a thread, it never animates in again. No typing dots, no one-by-one reveal. That holds however the thread is reached: reopened from the inbox, after a save load mid-conversation, after the phone screen is rebuilt, or after a Rewind. Only messages the player hasn't seen yet are revealed in stages. Typing dots still play only for a contact's reply to a response the player just sent (ticket 05).

Today the reveal start lives in two places. One is `phoneNav.revealFromIndex`, set only when the conversation is opened from the inbox and never moved on after a reply. The other is a per-instance cache inside the Messages app, which overrides state on reopen. If a fresh app instance reads the stale state index while the conversation is still selected, it replays the player's last reply and the contact's answer, typing dots included. Make state the single source of the "seen up to" point, and keep it current whenever new messages are shown in an open thread. A system does the writing, never the screen. Check whether any path rebuilds the phone screen with `selectedContactId` still set, and cover each one.

**Blocked by:** None — can start immediately (05 is complete).

**Relevant files:** `scenes/phone_apps/messages_app.gd` (`build`, `_reveal_from_index`, `_build_conversation`, `_reveal_remaining`), `systems/phone_nav.gd` (`select_conversation`, `back_to_messages`), `systems/contact_texts.gd` (`reply`), `systems/messages.gd` (`shows_typing`, `append`, `clear`), `autoload/GameState.gd` (`phoneNav` defaults), `autoload/SaveManager.gd` (`revealFromIndex` restore), `scenes/phone.gd` (`app_instance`, `_apps` cache), `tests/test_phone_nav.gd`, `tests/test_messages.gd`.

**Status:** ready-for-agent

- [ ] After a reply is shown, the state's reveal point covers the reply and the answer
- [ ] Rebuilding the conversation (new app instance, same contact selected) renders every already-shown message instantly, with no typing dots
- [ ] Loading a save made mid-conversation replays nothing already shown
- [ ] Reopening a thread from the inbox reveals only messages that arrived since it was last viewed
- [ ] Reply → typing dots → answer still works within one visit
- [ ] Tests cover the reveal-point update and the rebuild/reload cases; existing phone_nav and messages tests pass
