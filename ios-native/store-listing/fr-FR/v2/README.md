# VEKAID — App Store FR V2: Titanium Editorial
18 December 2026. **Marketing candidate, not final Store approval.** Revised in direct response to Kevin's criticism of the first pack: flat background, identical phones, repeated bottom navigation.

## Deliverables
* `VEKAID-AppStore-V2-Apercu.jpg`: panorama, seven panels in upload order.
* `export/01-accueil.png` … `export/07-invite.png`: individual RGB PNGs, 1206 × 2622, iPhone medium Dynamic Island format. Only one panel shows the full dock; device on panels 1 and 6 deliberately extends outside the canvas. Panels 2–5 use isolated real UI excerpts, not reconstructed controls.
* `export/manifest.json`: source and output hashes, crop regions, positions, rotation, intentional clipping and title bounds.
* `source/`: unchanged captures from the real iOS simulator artifact. The 3D decoration is **not part of the application**.
* `art/render_titanium.py`, `art/titanium.png`: original continuous Blender 4.3.2 Cycles scene and rendered RGBA background. Denoising unsupported in this Blender build; final render uses 32 samples, no denoising. No purchased artwork or external graphics.
* `generate.py`, `verify.py`, `PROOFGATE-results.txt`: offline renderer and reproducible verification.

## Regenerate
Python 3, Pillow 13.0.0, NumPy 2.3.5. Fonts Manrope (bundled with OFL). No network required when inputs present.
```bash
# Optional: re-render original titanium sculpture (Blender 4.3.2):
blender -b -t 7 --python art/render_titanium.py -- "$PWD/art/titanium.png"
python generate.py
python verify.py --negative
# Optional --archive /path/to/VEKAID-iOS26-Journey-screens-8647.zip checks original artifact bytes too.
```

Actual source: [PR 177](https://github.com/Vekaid-T-Engine/vekaid-app/pull/177), head 8647e725f6785bd808ed7952b9c4797a0f2c088b; [artifact 17177793418](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/50181348155/artifacts/17177793418), iOS 26 simulator; index commit 990540792864eeddc1c9c6fe68d62f530c00ced6. Archive SHA-256 9830ab95800587aa3172a0f360b2b19e5e0939bd7894ba08550a1279a539b302. CI run failed overall. Source content is historical simulator fixture data, not verified account or production activity. No app runtime change. Refresh the assets from the final release build, check privacy/demonstration data, other locales and supported device size sets before upload.

## Design references
See RESEARCH.md. Only design principles borrowed; all screenshot pixels are native VEKAID and background art is original. Apple App Review 2.3.3 requires showing the actual app in use; the design is a candidate, approval unverified. Do not upload the panorama JPEG as an individual screenshot.

Budget additional: 0 €. French iPhone only.
