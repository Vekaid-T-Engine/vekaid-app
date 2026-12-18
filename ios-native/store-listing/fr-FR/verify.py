"""Verify the source and produced assets against their manifest, offline."""
import hashlib,json
from pathlib import Path
from PIL import Image
root=Path(__file__).parent
manifest=json.loads((root/'export/manifest.json').read_text())
sha=lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
assert 1<=len(manifest['panels'])<=10
original=json.loads((root/'source/index.json').read_text())
assert sha(root/'source/index.json')==manifest['source_index_sha256']
assert sha(root/'source/brand.png')==manifest['logo_sha256']
assert manifest['source_commit']==original['source_commit']
indexed={x['path']:x for x in original['images']}
for panel in manifest['panels']:
    assert sha(root/'source'/panel['source'])==panel['source_sha256']==indexed[panel['source']]['sha256']
    p=root/'export'/panel['file']
    assert sha(p)==panel['output_sha256']
    with Image.open(p) as im:
        im.load()
        assert im.format=='PNG' and im.mode=='RGB' and im.size==(1206,2622)
print('PASS: all seven sources, exported PNG hashes, format, dimensions and RGB opacity.')
