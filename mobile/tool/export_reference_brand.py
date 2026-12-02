"""Export the original reference book mark for existing launcher asset slots."""
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]


def mark(size, inset=.14):
    image = Image.new('RGBA', (size, size), '#FBF8F0')
    artwork = Image.open(ROOT / 'assets/images/reference/mark-student.png').convert('RGBA')
    artwork.thumbnail((round(size*(1-2*inset)), round(size*(1-2*inset))), Image.Resampling.LANCZOS)
    image.alpha_composite(artwork, ((size-artwork.width)//2, (size-artwork.height)//2))
    return image.convert('RGB')


def main():
    for path in (ROOT/'web/icons').glob('*.png'):
        with Image.open(path) as original: size=original.width
        mark(size).save(path)
    mark(32).save(ROOT/'web/favicon.png')
    for path in (ROOT/'android/app/src/main/res').glob('mipmap-*/ic_launcher.png'):
        with Image.open(path) as original: size=original.width
        mark(size).save(path)
    icon_dir=ROOT/'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    for item in json.loads((icon_dir/'Contents.json').read_text())['images']:
        if 'filename' in item:
            size=round(float(item['size'].split('x')[0])*float(item['scale'].rstrip('x')))
            mark(size).save(icon_dir/item['filename'])
    for scale in [1,2,3]:
        name='LaunchImage'+('' if scale==1 else f'@{scale}x')+'.png'
        mark(120*scale).save(ROOT/'ios/Runner/Assets.xcassets/LaunchImage.imageset'/name)
    path=ROOT/'web/manifest.json'
    manifest=json.loads(path.read_text())
    manifest.update(background_color='#FBF8F0',theme_color='#176F63')
    path.write_text(json.dumps(manifest,indent=4)+'\n')


if __name__=='__main__': main()
