# Missions Web V23 → VEKAID Native (issue #164)

Contract: `vekaid.backup.v23`, schema 2 from Web 23.50.1 at `4ed08898fbc87f2257c5e3621ca41d09aff8dbe5` (`v23-core.js`, form and backup). This step imports **V23 IndexedDB tickets only**. Legacy Atlas/CommandDeck, proof register and Studio releases are separate contracts and are not covered by this step. Academy has its existing independent restore path.

1. In Web Settings, export a backup to Files. Keep the original file and do not clear Safari or uninstall an older app to perform the import.
2. In native Work, open **Import Web missions**, select the backup and review the proposed additions. Cancel to leave data untouched.
3. Confirm the import. Open a mission to see the context, outcome, constraints, acceptance, tests, evidence and completion status. Relaunch the app and check the same fields.
4. Edit a native copy and re-import the same backup. No duplicate or overwrite should be proposed. Local and Web copies are deliberately not synchronized.

Files are explicitly opened, bounded to 5 MB and read on-device. No upload, link opening or reading of Safari storage occurs. Import is additive; existing native entries win by Web source ID. A change to native data after the preview blocks the commit. The user-chosen JSON remains untouched. Duplicate IDs within a file, unknown formats, invalid rows and workspaces beyond storage limits fail without a partial import. Existing native missions decode as before (new fields are optional). No identity asset, bundle ID or deployment setting is touched.

Evidence scope: Foundation fixtures cover save/reload, strict source schema, duplicate handling, malformed or oversized input, stale previews and prior-native compatibility. The real Files picker/physical-iPhone restore remains a device acceptance check; no in-app or online migration has been performed on personal data.

Workspace v21 now additionally allows creating and editing local Second Brain, Studio and security notes. Editing preserves the entry ID and original date, checks for stale edits, and retains the existing JSON export format. This is a local notebook, not a way to rewrite remote Guardian evidence.
