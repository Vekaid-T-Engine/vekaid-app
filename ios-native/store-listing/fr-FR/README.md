# VEKAID — App Store screenshot kit / FR
**Candidate marketing assets — not an App Store submission.** 18 December 2026.

## Open
- `VEKAID-AppStore-Apercu.jpg`: panorama, seven cards in upload order.
- `export/01-accueil.png` … `export/07-invite.png`: individual RGB PNGs, 1206 × 2622, iPhone Dynamic Island medium display format. No alpha.
- `export/manifest.json`: hashes, source, headline, angle and crop.
- `source/`: seven unmodified simulator captures and their original full capture index; official VEKAID silver-V asset from VEKAID Site V3.
- `generate.py`: offline reproducible compositor. Fonts bundled with OFL license.

## Run
Python 3 with Pillow and NumPy installed; no network or app service needed.
```bash
python generate.py --sources source --index source/index.json --logo source/brand.png --bold-font fonts/Manrope_700Bold.ttf --regular-font fonts/Manrope_400Regular.ttf --output export
```
Tested using Pillow 13.0.0 and NumPy 2.3.5. All source hashes checked before output. Do not edit the index to bypass a mismatch. When native screenshots change, export the real new simulator screenshots and index through the existing pipeline; recheck every title and crop manually. Keep the final store set in FR; produce additional sets only from validated localized captures, not a French screenshot with translated headline.

## Source and concept
Video supplied by owner, 22.2 s, @apbuiltit / Adrian Partain, visually inspected eight frames (0, 2.86, 5.71, 8.57, 11.43, 14.29, 17.14, 20 s); audio not transcribed. Describes continuous background, value prop, main function, differentiator, varied phones, single statement, UI breakout, decoration. Applied in an original graphite/silver/titanium design. No third-party artwork, no claim of virality or competitor superiority.

Native [PR 177](https://github.com/Vekaid-T-Engine/vekaid-app/pull/177), head 8647e725f6785bd808ed7952b9c4797a0f2c088b; [artifact 17177793418](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/50181348155/artifacts/17177793418), iOS 26 simulator, merge checkout reported in source index: 990540792864eeddc1c9c6fe68d62f530c00ced6. Archive SHA-256 9830ab95800587aa3172a0f360b2b19e5e0939bd7894ba08550a1279a539b302. CI run failed overall; these captures are available but do not imply a green build. Example mission/academy content is test-fixture data, not evidence of user activity.

## Release gate
Apple official [screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) and [Guideline 2.3.3](https://developer.apple.com/help/app-review/guideline-reference/2-3-3-screenshots/) consulted 18 December 2026. Individual screenshots are valid size/type for the medium iPhone format. Final required displays, supported iPad devices, final live user flows and localizations must be reassessed at submission. The candidate must be refreshed from the final release build; no upload or App Store acceptance claimed. Android native remains incomplete; do not reuse iOS screenshots for its listing. No claim of production Google login, cloud sync, actual Premium value, working remote intelligence or generated video. No signature, purchase, or CI rerun performed.

Do not upload the panorama JPEG as an individual screenshot. Use the seven exported PNGs in numerical order only after final approval.
