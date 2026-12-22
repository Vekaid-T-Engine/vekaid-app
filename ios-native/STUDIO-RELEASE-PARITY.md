# Studio and Release & Discover (#164)

Reference: VEKAID Web 23.50.1, commit 4ed08898fbc87f2257c5e3621ca41d09aff8dbe5, v23-core.js studio(), releaseChecks and releaseCenter(). Work now links to Studio and Release & Discover. Studio uses the existing real project catalogue with the same four filters as web; neither UI launches third-party creative tools. Release shows the same 14 check IDs, on-device persistence and manual toggling; completing an item is not proof of service verification.

The release import reads only releases from vekaid.backup.v23 schema 2 with explicit Files selection and confirmation. Existing rows win, duplicate IDs and malformed/oversize imports are refused, stale confirmations cannot overwrite a change. The local store is separate and atomic with complete iOS file protection. No automatic transfer or connection to a third party. French and English copy are included for these new panels; complete translation and physical Files-picker acceptance remain outstanding.

Portable Swift tests cover the original IDs/shape, import conflicts and stale plans, rejects, and persistence when reopening storage. The UI journey exercises Work → Studio → Release on iOS CI. Neither test represents full parity coverage or a signed physical-iPhone installation.
