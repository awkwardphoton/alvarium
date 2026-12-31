#!/usr/bin/env python3
"""Cached artist portraits: MusicBrainz identity -> Wikidata P18 -> Commons."""
import fcntl
import hashlib
import html
import json
import os
from pathlib import Path
import re
import sys
import tempfile
import time
from urllib.parse import urlencode, urlparse
from urllib.request import Request, urlopen

AGENT = 'NebulaMusicPlayer/0.1 (Alvarium desktop artist portraits)'

def fetch(url, limit=5_000_000):
    with urlopen(Request(url, headers={'User-Agent': AGENT}), timeout=20) as response:
        data = response.read(limit + 1)
        if len(data) > limit: raise ValueError('Image or response too large')
        return data

def request_json(url):
    if url.startswith('https://musicbrainz.org/'):
        lock_path = Path(tempfile.gettempdir()) / ('nebula-musicbrainz-' + str(os.getuid()) + '.lock')
        with lock_path.open('a+') as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            lock.seek(0)
            try: previous = float(lock.read() or '0')
            except ValueError: previous = 0
            time.sleep(max(0, 1.05 - (time.time() - previous)))
            try: return json.loads(fetch(url))
            finally:
                lock.seek(0); lock.truncate(); lock.write(str(time.time())); lock.flush()
    return json.loads(fetch(url))

def plain(value):
    return html.unescape(re.sub('<[^>]*>', '', value or ''))

def resolve_artist(name, get=request_json):
    quoted = '"' + name.replace('\\', '\\\\').replace('"', '\\"') + '"'
    candidates = get('https://musicbrainz.org/ws/2/artist?' + urlencode({'query':'artist:'+quoted,'fmt':'json','limit':8})).get('artists', [])
    exact = [artist for artist in candidates if artist.get('name','').casefold() == name.casefold() and int(artist.get('score',0)) >= 95]
    if len(exact) != 1: return {}  # Never silently choose between namesakes.
    mbid = exact[0]['id']
    details = get('https://musicbrainz.org/ws/2/artist/'+mbid+'?inc=url-rels&fmt=json')
    wikidata = next((item.get('url',{}).get('resource','') for item in details.get('relations',[]) if item.get('type')=='wikidata'), '')
    match = re.fullmatch(r'https?://(?:www\.)?wikidata\.org/wiki/(Q\d+)',wikidata)
    if not match: return {}
    entity = match[1]
    claims = get('https://www.wikidata.org/wiki/Special:EntityData/'+entity+'.json').get('entities',{}).get(entity,{}).get('claims',{}).get('P18',[])
    files = [claim.get('mainsnak',{}).get('datavalue',{}).get('value') for claim in claims if claim.get('rank')!='deprecated']
    if not files or not isinstance(files[0],str): return {}
    data = get('https://commons.wikimedia.org/w/api.php?'+urlencode({'action':'query','format':'json','formatversion':2,'prop':'imageinfo','titles':'File:'+files[0],'iiprop':'url|extmetadata','iiurlwidth':512}))
    pages = data.get('query',{}).get('pages',[])
    info = next((page['imageinfo'][0] for page in pages if page.get('imageinfo')),None)
    if not info: return {}
    url = info.get('thumburl',info.get('url',''))
    if urlparse(url).scheme!='https' or urlparse(url).hostname!='upload.wikimedia.org': return {}
    meta = info.get('extmetadata',{})
    return {'download':url,'source':info.get('descriptionurl',''),'artistUrl':'https://musicbrainz.org/artist/'+mbid,
            'credit':plain(meta.get('Artist',{}).get('value','')),
            'license':plain(meta.get('LicenseShortName',{}).get('value',''))}

def _portrait(name, cache):
    key = hashlib.sha256(name.casefold().encode()).hexdigest()
    record_file = cache / (key+'.json')
    try:
        saved = json.loads(record_file.read_text())
        lifetime = 30*86400 if saved.get('image') else 86400
        if time.time()-saved.get('updated',0)<lifetime and (not saved.get('image') or Path(saved['image'].removeprefix('file://')).is_file()): return saved
    except (OSError, ValueError): pass
    result = {'artist':name,'image':'','updated':time.time()}
    try:
        resolved = resolve_artist(name)
        if resolved:
            data = fetch(resolved.pop('download'))
            if not (data.startswith(b'\xff\xd8\xff') or data.startswith(b'\x89PNG\r\n\x1a\n') or data[:4]==b'RIFF'): raise ValueError('Unsupported image format')
            image = cache / (key+'.image')
            temporary = image.with_suffix('.tmp')
            temporary.write_bytes(data); os.replace(temporary,image)
            result.update(resolved,image=image.as_uri())
    except Exception as error:
        result['error'] = str(error)
        result['updated'] = time.time()-23*3600  # Retry transient failures in an hour.
    temporary = record_file.with_suffix('.json.tmp')
    temporary.write_text(json.dumps(result)); os.replace(temporary,record_file)
    return result

def portrait(name, cache):
    key = hashlib.sha256(name.casefold().encode()).hexdigest()
    with (cache / (key+'.lock')).open('a') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        return _portrait(name,cache)

if __name__=='__main__':
    cache = Path(os.environ.get('XDG_CACHE_HOME',str(Path.home()/'.cache'))) / 'alvarium/artist-images'
    cache.mkdir(parents=True,exist_ok=True)
    names = json.loads(sys.argv[1])
    for name in dict.fromkeys(names):
        if isinstance(name,str) and name.strip() and name not in ('Unknown artist','Various Artists'):
            print(json.dumps(portrait(name,cache)),flush=True)
