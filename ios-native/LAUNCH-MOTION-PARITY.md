# Motion parity checkpoint (#164)

Web reference: 23.50.1, commit `4ed08898fbc87f2257c5e3621ca41d09aff8dbe5`.

| Web behavior | Native status |
|---|---|
| `vekRing`, `vekSweepIn`, `vekSweep`, `vekHalo`, `vekVIntro`, `vekBrand` | Native intro implements the ring pulses, directional sweep, halo, V settle and delayed wordmark using a single elapsed timeline. The approved V shape, finish, app icon and launch assets are unchanged. Motion lasts 1.16 seconds before the existing fade, with no delay to start loading data. |
| Web motion reduction | iOS or app setting skips the animated ident. No timeline updates in an inactive scene. Increased Contrast and Reduce Transparency suppress the halo. |
| Open radar | Existing native home radar remains independent of introductory animation and never depicts telemetry. |
| Panel entrance, tab activation, navigation back | Standard native push, sheet and tab navigation exist. Web dock drag indicator/gesture and all per-panel Web microanimations are not verified as migrated. |

Evidence: pure Swift tests assert initial/middle/final states and reduced-motion/inactive behavior. This is not a recording or a visual timing claim across devices. A cold launch, interruption, app/system reduced-motion setting and iPhone playback remain device checks.
