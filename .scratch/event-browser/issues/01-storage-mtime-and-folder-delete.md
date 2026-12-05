# 01 — Storage: last-modified times + folder delete

**What to build:** Groundwork for the event browser. The storyboard tool's storage layer (both the folder backend and the server backend) can report when each file was last modified, and can delete a whole folder, so later tickets can show "last edit" per variant and hard-delete a storyboard's board folder. No visible UI change yet.

**Blocked by:** None — can start immediately.

**Relevant files:**
- `tools/storyboard.html` — folder backend (~line 2330, `list`/`remove`), server backend (~line 2359), storage helpers (`listDirEntries`, `fileNamesIn`, ~line 2402)
- `tools/storyboard_server.js` — `/api/list` (~line 217), `/api/delete` (~line 221; currently refuses directories), `WRITE_DIRS`
- `tools/test_storyboard_server.js`

**Status:** ready-for-agent

- [ ] Listing a folder returns each file's last-modified time (ms since epoch) in both backends; existing callers keep working unchanged
- [ ] Folder delete removes a directory and everything in it, in both backends
- [ ] Server refuses folder delete outside the write roots, and refuses deleting a write root itself (e.g. all of `.scratch/`)
- [ ] Plain file delete behaves exactly as before
- [ ] Server tests cover: mtime in list, recursive folder delete, refusal outside write roots, refusal of a root itself
- [ ] `node tools/test_storyboard_server.js` and `node tools/test_storyboard.js` pass
