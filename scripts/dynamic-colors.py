#!/usr/bin/env python3
"""Generate cached Material 3 light/dark color roles for Alvarium."""
import argparse
import hashlib
import io
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from urllib.parse import unquote, urlparse
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parent.parent


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', choices=['wallpaper', 'manual'], default='wallpaper')
    parser.add_argument('--seed', default='#566383')
    parser.add_argument('--variant', choices=['tonalspot', 'vibrant', 'expressive', 'neutral', 'fidelity', 'content', 'monochrome', 'rainbow', 'fruitsalad'], default='tonalspot')
    parser.add_argument('--contrast', type=float, default=0)
    parser.add_argument('--refresh', action='store_true')
    parser.add_argument('--wallpaper', type=Path, help='Prepare colors for this image before it is displayed')
    parser.add_argument('--artwork', help='Generate a separate palette from a local or HTTP artwork URL')
    args = parser.parse_args()
    if not re.fullmatch(r'#[0-9a-fA-F]{6}', args.seed):
        parser.error('--seed must be a six-digit hex color')
    if not -1 <= args.contrast <= 1:
        parser.error('--contrast must be between -1 and 1')
    wallpaper = None
    if args.artwork:
        parsed = urlparse(args.artwork)
        if parsed.scheme in ('', 'file'):
            wallpaper = Path(unquote(parsed.path)).expanduser().resolve(strict=True)
        elif parsed.scheme not in ('http', 'https'):
            parser.error('artwork must be a local file or HTTP URL')
    elif args.source == 'wallpaper' and args.wallpaper:
        wallpaper = args.wallpaper.expanduser().resolve(strict=True)
    elif args.source == 'wallpaper':
        result = subprocess.run([str(ROOT / 'scripts/lock-wallpaper')], capture_output=True, text=True, timeout=5, check=True)
        paths = json.loads(result.stdout)
        for output in sorted(paths):
            path = Path(unquote(urlparse(paths[output]).path))
            if path.is_file():
                wallpaper = path
                break
    key = [args.source, args.seed.lower(), args.variant, args.contrast,
           str(wallpaper) if wallpaper else None, wallpaper.stat().st_mtime_ns if wallpaper else None]
    cache = ROOT / '.cache/dynamic-colors.json'
    if args.artwork:
        key.append(args.artwork)
        digest = hashlib.sha256(json.dumps(key).encode()).hexdigest()
        cache = ROOT / '.cache/artwork-colors' / (digest + '.json')
    try:
        saved = json.loads(cache.read_text())
        if saved.get('key') == key and not args.refresh:
            print(json.dumps(saved))
            return
    except (OSError, ValueError):
        pass
    from material_color_utilities import Variant, theme_from_color, theme_from_image
    from PIL import Image
    variant = getattr(Variant, args.variant.upper())
    if wallpaper or args.artwork:
        image_source = wallpaper
        if not image_source:
            with urlopen(args.artwork, timeout=10) as response:
                payload = response.read(10 * 1024 * 1024 + 1)
            if len(payload) > 10 * 1024 * 1024:
                raise ValueError('Artwork exceeds 10 MB')
            image_source = io.BytesIO(payload)
        with Image.open(image_source) as image:
            image.thumbnail((256, 256))
            theme = theme_from_image(image.convert('RGBA'), args.contrast, variant)
    else:
        theme = theme_from_color(args.seed, args.contrast, variant)
    data = theme.dict()
    data.update(key=key, wallpaper=str(wallpaper) if wallpaper else '', source=args.source)
    cache.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(dir=cache.parent, prefix='.colors-')
    try:
        with os.fdopen(fd, 'w') as output:
            json.dump(data, output)
        os.replace(temporary, cache)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)
    print(json.dumps(data))


if __name__ == '__main__':
    try:
        main()
    except Exception as error:
        print(f'Dynamic colors: {error}', file=sys.stderr)
        raise SystemExit(1)
