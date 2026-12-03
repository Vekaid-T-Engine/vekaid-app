"""Rebuild the master SVGs and iOS PNGs using Inkscape and Pillow."""
from io import BytesIO
from pathlib import Path
import subprocess

from PIL import Image

brand = Path(__file__).resolve().parent
assets = brand.parent / 'App/Assets.xcassets'
# Historical VEKAID path, shared with VEKAIDMark in SwiftUI.
path = 'M34 34 L80 128 L126 34'
defs = '''
  <linearGradient id="silver" x1="0%" y1="0%" x2="72%" y2="100%">
    <stop stop-color="#fff"/><stop offset=".37" stop-color="#f8f8f8"/>
    <stop offset=".78" stop-color="#d6d6d6"/><stop offset="1" stop-color="#ababab"/>
  </linearGradient>
'''
mark = f'<path d="{path}" fill="none" stroke="url(#silver)" stroke-width="18" stroke-linecap="round" stroke-linejoin="round"/>'
def svg(body, definitions=''):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 160 160"><defs>{defs}{definitions}</defs>{body}</svg>\n'

def render(name, content, folder, size=1024, mode='RGB'):
    source = brand / f'{name}.svg'
    source.write_text(content)
    image = subprocess.run(['inkscape', str(source), '--export-type=png', '--export-filename=-',
                            f'--export-width={size}', f'--export-height={size}'],
                           capture_output=True, check=True).stdout
    Image.open(BytesIO(image)).convert(mode).save(assets / folder / f'{name}.png', optimize=True)

for name, colors in [('AppIcon', ('#363636', '#1d1d1d', '#101010')),
                     ('AppIconDark', ('#252525', '#151515', '#070707'))]:
    background = f'''<radialGradient id="graphite" cx="30%" cy="17%" r="94%">
      <stop stop-color="{colors[0]}"/><stop offset=".54" stop-color="{colors[1]}"/><stop offset="1" stop-color="{colors[2]}"/>
    </radialGradient>'''
    shadow = f'<path d="{path}" transform="translate(0 1.65)" fill="none" stroke="#080808" stroke-width="19" stroke-linecap="round" stroke-linejoin="round"/>'
    render(name, svg(f'<rect width="160" height="160" fill="url(#graphite)"/>{shadow}{mark}', background), 'AppIcon.appiconset')

render('AppIconTinted', svg(f'<rect width="160" height="160" fill="#141414"/>{mark}'), 'AppIcon.appiconset', mode='L')
render('LaunchMark', svg(mark), 'LaunchMark.imageset', size=456, mode='RGBA')
