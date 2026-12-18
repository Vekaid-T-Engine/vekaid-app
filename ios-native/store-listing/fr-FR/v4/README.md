# VEKAID — App Store FR V4: Graphite
18 December 2026. **Marketing candidate — not App Store approval.**
Direct user feedback: restore V2's exact original backdrop, replace blue hardware with matte black iPhone-style hardware, remove gaming typography. Use normal case Manrope and restrained editorial copy. V3 phone model and genuine native captures reused, no detached UI cards.

## Contents
- `export/01-accueil.png` … `export/07-invite.png`: 7 individual opaque RGB PNGs (1206 × 2622), in upload order for the target iPhone display family.
- `VEKAID-AppStore-V4-Apercu.jpg`: panorama for visual review only, not for individual App Store upload.
- `source/`: unchanged iOS simulator screenshots, source index and brand mark.
- `art/render_phones.py`: original Blender 4.3.2 device mesh, exact screen textures, neutral studio lighting, black anodized body, distinct poses. `render/`: full-resolution transparent render outputs and Blender log. `art/render_titanium.py` / `titanium.png`: V2 original sculpture and panorama.
- `generate.py`, `verify.py`, `export/manifest.json`, `PROOFGATE-results.txt`: offline composition, integrity tests, provenance. Typography is Manrope regular and bold, OFL notice bundled.
- `RESEARCH.md`: consulted visual references and design choices.

## Reproduce
Python 3 + Pillow and NumPy (requirements.txt). Blender 4.3.2; Cycles, 36 samples, no denoiser in installed build.
```bash
blender -b -t 7 --python art/render_phones.py -- "$PWD" 0,1,2,3,4,5,6 100
python generate.py
python verify.py --negative
# Optional verify.py --archive /path/to/original-simulator-artifact.zip --negative
```
For the final images, original source screenshots are embedded on modelled hardware, not retouched to add functionality. Five views purposely extend past the crop, reducing repetitive navigation emphasis. A 3D model resembles an actual device, but this is not photography or a physical-device test.

Source: [PR 177](https://github.com/Vekaid-T-Engine/vekaid-app/pull/177), head 8647e725f6785bd808ed7952b9c4797a0f2c088b; [artifact 17177793418](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/50181348155/artifacts/17177793418), iOS 26 simulator; index commit 990540792864eeddc1c9c6fe68d62f530c00ced6. Archive SHA-256 9830ab95800587aa3172a0f360b2b19e5e0939bd7894ba08550a1279a539b302. CI run failed overall. Source contains simulator fixture content rather than verified account or production activity. Refresh from final release, check privacy/demonstration data, other locales and required additional device size sets before upload.

Apple App Store Review 2.3.3 requires showing actual app in use; marketing artwork is not a substitute for real functionality. No App Store Connect submission or approval and no independent review claimed. No native branch or runtime changes. Budget additional: 0 €.
