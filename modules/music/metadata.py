"""Nebula metadata lookup and explicitly requested, backed-up tag edits."""
import base64
import fcntl
import hashlib
import io
import json
import os
from pathlib import Path
import re
import shutil
import sys
import tempfile
import time
from urllib.parse import unquote, urlparse
import requests
from PIL import Image
import mutagen
from mutagen.flac import FLAC, Picture
from mutagen.id3 import APIC, TIT2, TPE1, TALB, TDRC, TCON, TRCK
from mutagen.mp4 import MP4, MP4Cover

USER_AGENT = 'NebulaMusicPlayer/0.1 (Alvarium desktop metadata editor)'
FIELDS = ('title', 'artist', 'album', 'date', 'genre', 'tracknumber')
EDITABLE = {'.mp3', '.flac', '.m4a', '.m4b', '.ogg', '.opus', '.wav', '.aiff', '.aif'}

def local_path(url):
    parsed = urlparse(url)
    if parsed.scheme != 'file' or parsed.netloc not in ('', 'localhost'):
        raise ValueError('Choose a local music file.')
    return Path(unquote(parsed.path)).resolve(strict=True)

def quoted(value):
    return '"' + str(value).replace('\\', '\\\\').replace('"', '\\"') + '"'

def search(payload):
    title, artist = str(payload.get('title', '')).strip(), str(payload.get('artist', '')).strip()
    scope = payload.get('scope', 'song')
    if not title: raise ValueError('Enter a title or name to search for.')
    entity = 'artist' if scope == 'artist' else 'release' if scope == 'album' else 'recording'
    query = entity + ':' + quoted(title)
    if entity != 'artist' and artist and artist != 'Unknown artist': query += ' AND artist:' + quoted(artist)
    # One search per second, including across overlapping editor processes.
    lock_path = Path(tempfile.gettempdir()) / ('nebula-musicbrainz-' + str(os.getuid()) + '.lock')
    with lock_path.open('a+') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        lock.seek(0)
        try: previous = float(lock.read() or '0')
        except ValueError: previous = 0
        time.sleep(max(0, 1.05 - (time.time() - previous)))
        try:
            response = requests.get('https://musicbrainz.org/ws/2/' + entity,
                params={'query': query, 'fmt': 'json', 'limit': 8},
                headers={'User-Agent': USER_AGENT}, timeout=(10, 25))
            response.raise_for_status()
            records = response.json().get({'artist':'artists', 'release':'releases', 'recording':'recordings'}[entity], [])
        finally:
            lock.seek(0); lock.truncate(); lock.write(str(time.time())); lock.flush()
    results, seen = [], set()
    for record in records:
        credit = ''.join(entry.get('name', entry.get('artist', {}).get('name', '')) + entry.get('joinphrase', '') for entry in record.get('artist-credit', []))
        if entity == 'artist':
            results.append({'title':record.get('name',''), 'artist':record.get('name',''), 'album':'', 'date':'', 'coverUrl':''})
            continue
        releases = [record] if entity == 'release' else record.get('releases', []) or [{}]
        for release in releases[:3]:
            key = (record.get('id'), release.get('id'))
            if key in seen: continue
            seen.add(key)
            release_id = release.get('id', '')
            results.append({'title': record.get('title', ''), 'artist': credit,
                'album': release.get('title', ''), 'date': release.get('date', record.get('first-release-date', '')),
                'score': record.get('score', 0), 'releaseId': release_id,
                'coverUrl': 'https://coverartarchive.org/release/' + release_id + '/front-500' if re.fullmatch(r'[0-9a-f-]{36}', release_id) else ''})
    return {'results': results}

def cover_bytes(url):
    if not url: return None
    if url.startswith('file:'):
        path = local_path(url)
        if path.stat().st_size > 20 * 1024 * 1024: raise ValueError('Cover image is larger than 20MB.')
        data = path.read_bytes()
    else:
        parsed = urlparse(url)
        if parsed.scheme != 'https' or parsed.netloc != 'coverartarchive.org':
            raise ValueError('Online artwork must come from Cover Art Archive.')
        response = requests.get(url, headers={'User-Agent': USER_AGENT}, timeout=(10,25), stream=True)
        response.raise_for_status()
        with response:
            chunks, total = [], 0
            for chunk in response.iter_content(65536):
                total += len(chunk)
                if total > 20 * 1024 * 1024: raise ValueError('Cover image is larger than 20MB.')
                chunks.append(chunk)
            data = b''.join(chunks)
    with Image.open(io.BytesIO(data)) as image:
        image.load()
        image = image.convert('RGB')
        image.thumbnail((1600,1600))
        result = io.BytesIO(); image.save(result, format='JPEG', quality=92)
        return result.getvalue(), image.width, image.height

def set_cover(path, cover, remove=False):
    audio = mutagen.File(path)
    if audio.tags is None: audio.add_tags()
    if isinstance(audio, FLAC):
        audio.clear_pictures()
        if cover:
            data, width, height = cover
            picture = Picture(); picture.type = 3; picture.mime = 'image/jpeg'
            picture.data = data; picture.width = width; picture.height = height; picture.depth = 24
            audio.add_picture(picture)
    elif isinstance(audio, MP4):
        audio.tags.pop('covr',None)
        if cover: audio.tags['covr'] = [MP4Cover(cover[0], imageformat=MP4Cover.FORMAT_JPEG)]
    elif hasattr(audio.tags, 'delall'):
        audio.tags.delall('APIC')
        if cover: audio.tags.add(APIC(encoding=3,mime='image/jpeg',type=3,desc='Front cover',data=cover[0]))
    else:
        for key in ('metadata_block_picture', 'coverart', 'coverartmime'):
            if key in audio.tags: del audio.tags[key]
        if cover:
            data,width,height=cover
            picture=Picture(); picture.type=3; picture.mime='image/jpeg'; picture.data=data
            picture.width=width; picture.height=height; picture.depth=24
            audio.tags['metadata_block_picture']=[base64.b64encode(picture.write()).decode('ascii')]
    audio.save()

def fetch_cover(payload):
    cover = cover_bytes(payload.get('coverUrl', ''))
    if not cover: raise ValueError('Choose a release with artwork.')
    data = cover[0]
    cache = Path(os.environ.get('XDG_CACHE_HOME', str(Path.home()/'.cache'))) / 'alvarium/metadata-art'
    cache.mkdir(parents=True, exist_ok=True)
    image = cache / (hashlib.sha256(data).hexdigest() + '.jpg')
    image.write_bytes(data)
    return {'coverUrl': image.as_uri()}

def write_tags(path, tags, fields=FIELDS):
    audio = mutagen.File(path, easy=True)
    if audio is None: raise ValueError('Could not read this audio file.')
    if audio.tags is None: audio.add_tags()
    if hasattr(audio.tags, 'delall'):
        frames = dict(title=TIT2, artist=TPE1, album=TALB, date=TDRC, genre=TCON, tracknumber=TRCK)
        for key, frame in frames.items():
            if key not in fields: continue
            audio.tags.delall(frame.__name__)
            if tags.get(key): audio.tags.add(frame(encoding=3, text=[tags[key]]))
    else:
        for key in fields:
            if tags.get(key): audio[key]=[tags[key]]
            elif key in audio: del audio[key]
    audio.save()

def save(payload):
    source = local_path(payload.get('url', ''))
    if source.suffix.lower() not in EDITABLE:
        raise ValueError('Tag editing supports MP3, FLAC, M4A, Ogg, Opus, WAV and AIFF.')
    tags = {key: str(payload.get('tags', {}).get(key, '')).strip() for key in FIELDS}
    if tags['tracknumber'] and not re.fullmatch(r'\d+(?:/\d+)?', tags['tracknumber']):
        raise ValueError('Track number must be a number, optionally followed by /total.')
    cover = cover_bytes(payload.get('coverUrl', ''))
    fd, name = tempfile.mkstemp(prefix='.nebula-tags-', suffix=source.suffix, dir=source.parent)
    os.close(fd)
    temporary = Path(name)
    try:
        shutil.copy2(source, temporary)
        write_tags(temporary, tags)
        if cover or payload.get('removeCover'): set_cover(temporary, cover, bool(payload.get('removeCover')))
        backup_root = Path(os.environ.get('XDG_DATA_HOME', str(Path.home()/'.local/share'))) / 'alvarium/music-tag-backups'
        backup = backup_root / hashlib.sha256(str(source).encode()).hexdigest() / str(time.time_ns()) / source.name
        backup.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, backup)
        os.replace(temporary, source)
    finally:
        temporary.unlink(missing_ok=True)
    return {'backup': str(backup), 'url': source.as_uri()}

def save_bulk(payload):
    sources = list(dict.fromkeys(local_path(url) for url in payload.get('urls', [])))
    if not sources: raise ValueError('No songs selected.')
    fields = tuple(payload.get('tags', {}).keys())
    if any(key not in ('artist', 'album', 'date', 'genre') for key in fields):
        raise ValueError('Bulk edits accept shared fields only; title and track number are preserved.')
    if not fields and not payload.get('coverUrl') and not payload.get('removeCover'):
        raise ValueError('Select a shared field or artwork change.')
    tags = {key: str(payload['tags'][key]).strip() for key in fields}
    cover = cover_bytes(payload.get('coverUrl', ''))
    staged, committed = [], []
    backup_root = Path(os.environ.get('XDG_DATA_HOME', str(Path.home()/'.local/share'))) / 'alvarium/music-tag-backups' / ('bulk-' + str(time.time_ns()))
    try:
        for index, source in enumerate(sources):
            if source.suffix.lower() not in EDITABLE: raise ValueError('Unsupported audio format: ' + source.name)
            fd, name = tempfile.mkstemp(prefix='.nebula-tags-', suffix=source.suffix, dir=source.parent)
            os.close(fd)
            temporary = Path(name)
            backup = backup_root / str(index) / source.name
            staged.append((source, temporary, backup))
            shutil.copy2(source, temporary)
            if fields: write_tags(temporary, tags, fields)
            if cover or payload.get('removeCover'): set_cover(temporary, cover, bool(payload.get('removeCover')))
            backup.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, backup)
        for source, temporary, backup in staged:
            os.replace(temporary, source)
            committed.append((source, backup))
    except Exception:
        for source, backup in reversed(committed): shutil.copy2(backup, source)
        raise
    finally:
        for _, temporary, _ in staged: temporary.unlink(missing_ok=True)
    return {'url': sources[0].as_uri(), 'backup': str(backup_root), 'count': len(sources)}

if __name__ == '__main__':
    try:
        payload = json.loads(sys.argv[2])
        result = {'search':search, 'cover':fetch_cover, 'save':save, 'save-bulk':save_bulk}[sys.argv[1]](payload)
        print(json.dumps({'ok':True, **result}))
    except requests.HTTPError as error:
        message = 'This release has no artwork. Choose another match or a local image.' if error.response is not None and error.response.status_code == 404 else 'The metadata or artwork service is unavailable. Try again later.'
        print(json.dumps({'ok':False, 'error':message}))
    except Exception as error:
        print(json.dumps({'ok':False, 'error':str(error)}))
