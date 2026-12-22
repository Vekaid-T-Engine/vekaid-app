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
  <linearGradient id="silver" gradientUnits="userSpaceOnUse" x1="66" y1="27" x2="95" y2="137">
    <stop stop-color="#f8f8f8"/><stop offset=".29" stop-color="#d5d5d5"/>
    <stop offset=".49" stop-color="#9d9d9d"/><stop offset=".65" stop-color="#e4e4e4"/>
    <stop offset=".84" stop-color="#f3f3f3"/><stop offset="1" stop-color="#878787"/>
  </linearGradient>
  <linearGradient id="ripple" gradientUnits="userSpaceOnUse" x1="25" y1="64" x2="138" y2="92">
    <stop stop-color="#fff" stop-opacity=".08"/><stop offset=".23" stop-color="#fff" stop-opacity=".92"/>
    <stop offset=".50" stop-color="#fff" stop-opacity=".48"/><stop offset=".75" stop-color="#fff" stop-opacity=".86"/>
    <stop offset="1" stop-color="#fff" stop-opacity=".10"/>
  </linearGradient>
'''
shape = f'<path d="{path}" fill="none" stroke-width="18" stroke-linecap="round" stroke-linejoin="round"'
mark = shape + ' stroke="url(#silver)"/>'
# An irregular reflected light strip, clipped to the V rather than decorating the background.
defs += '<mask id="mark-mask" maskUnits="userSpaceOnUse" x="0" y="0" width="160" height="160">' + shape + ' stroke="white"/></mask>'
liquid = mark + """<g mask="url(#mark-mask)">
  <path fill="#343434" opacity=".29" d="M17 72 C39 58 47 74 64 79 C87 89 105 53 130 56 Q142 58 146 66 C115 51 98 99 68 90 C44 83 36 68 17 81Z"/>
  <path fill="url(#ripple)" d="M16 65 C41 49 48 69 65 74 C87 81 107 45 131 49 Q144 51 149 59 C120 44 97 91 67 83 C44 76 35 59 16 73Z"/>
  <path d="M28 34 L76 132 Q81 139 87 130 L132 36" fill="none" stroke="#fff" stroke-width="1.5" opacity=".22" stroke-linecap="round"/>
</g>"""

def svg(body, definitions=''):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 160 160"><defs>{defs}{definitions}</defs>{body}</svg>\n'

def render(name, content, folder, size=1024, mode='RGB'):
    source = brand / f'{name}.svg'
    source.write_text(content)
    image = subprocess.run(['inkscape', str(source), '--export-type=png', '--export-filename=-',
                            f'--export-width={size}', f'--export-height={size}'],
                           capture_output=True, check=True).stdout
    Image.open(BytesIO(image)).convert(mode).save(assets / folder / f'{name}.png', optimize=True)

for name, colors in [('AppIcon', ('#262626', '#161616', '#090909')),
                     ('AppIconDark', ('#1c1c1c', '#101010', '#050505'))]:
    background = f'''<radialGradient id="graphite" cx="30%" cy="17%" r="94%">
      <stop stop-color="{colors[0]}"/><stop offset=".54" stop-color="{colors[1]}"/><stop offset="1" stop-color="{colors[2]}"/>
    </radialGradient>'''
    shadow = f'<path d="{path}" transform="translate(0 1.65)" fill="none" stroke="#080808" stroke-width="19" stroke-linecap="round" stroke-linejoin="round"/>'
    render(name, svg(f'<rect width="160" height="160" fill="url(#graphite)"/>{shadow}{liquid}', background), 'AppIcon.appiconset')

render('AppIconTinted', svg(f'<rect width="160" height="160" fill="#141414"/>{mark}'), 'AppIcon.appiconset', mode='L')
render('LaunchMark', svg(liquid), 'LaunchMark.imageset', size=456, mode='RGBA')
