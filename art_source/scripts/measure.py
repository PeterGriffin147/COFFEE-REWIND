"""Compare local QA exports with the immutable v1.0 ZIPs. No package is written.
python art_source/scripts/measure.py <v1-release-folder> [--root <candidate-project>]
"""
import argparse
import hashlib
from io import BytesIO
import json
from pathlib import Path
import re
from statistics import mean
import struct
from zipfile import ZipFile, ZIP_DEFLATED

from mesh_stats import stats, ROOT


def directory(pck):
    assert pck[:8] == b'GDPC\x04\0\0\0'
    pos, = struct.unpack_from('<Q', pck, 32)
    count, = struct.unpack_from('<I', pck, pos)
    pos += 4
    paths = []
    for _ in range(count):
        n, = struct.unpack_from('<I', pck, pos)
        pos += 4
        paths.append(pck[pos:pos+n].rstrip(b'\0').decode())
        pos += n + 36
    assert len(set(paths)) == count and 0 <= len(pck)-pos < 32
    return paths


def pack(platform, old, qa):
    original = old / f'Coffee_Rewind_v1.0_{platform}.zip'
    digest = hashlib.sha256(original.read_bytes()).hexdigest()
    assert digest in (old/'SHA256SUMS.txt').read_text(encoding='utf-8-sig').lower()
    result = {'v10_sha256': digest, 'v10_archive': original.stat().st_size}
    with ZipFile(original) as z:
        entries = {p: z.read(p) for p in z.namelist()}
    runtime = [p for p in entries if not p.endswith('.txt')]
    for label in ('v10','pilot'):
        if label == 'pilot':
            for name in runtime:
                entries[name] = (qa/platform/name).read_bytes()
        pck = next(b for k,b in entries.items() if k.endswith('.pck'))
        paths = directory(pck)
        assert not [p for p in paths if any(s in p for s in
                    ('art_source/', '.blend', 'tests/', 'docs/', 'build/', 'release/', '.py', '.ps1'))]
        if label == 'pilot':
            for name in ('macchiato.glb', 'espresso.glb', 'crema.glb', 'demitasse.glb',
                         'crema_CremaTint.png','crema_CremaRelief.png','demitasse_KilnTransfer.png'):
                assert any(name in p for p in paths), name
        dest = BytesIO()
        with ZipFile(dest,'w',compression=ZIP_DEFLATED,compresslevel=6) as output:
            for name,data in entries.items():
                output.writestr(name, data)
        result[label] = {'zip_deflate6': dest.tell(), 'files':len(entries),
                         'pck':len(pck), 'pck_entries':len(paths)}
    return result


def measure(root, old):
    qa = root/'build/art_qa'
    result = {'units':'bytes, ms, frames/s. Compared in-memory ZIPs use the same historical txt files.',
              'settings':'Godot 4.7.2 Steam / RTX 4070 / GL 3.3 / 1280x720 / vsync off / fixed-fps 60 / Dummy audio / seed 3',
              'packages':{p:pack(p,old,qa) for p in ('Web','Windows')}}
    for label in ('old','pilot'):
        runs = []
        for i in range(1,4):
            log = (qa/f'pair_{label}_{i}.log').read_text(encoding='utf-8')
            assert 'PASS complete run and replay' in log and 'jumps=52 deaths=0 restarts=1' in log
            line = next(l for l in log.splitlines() if l.startswith('ART_ROUTE'))
            runs.append({k:float(v) for k,v in re.findall(r'(\w+)=([\d.]+)',line)})
        assert all(r['frames']==12536 for r in runs)
        summary = {k:mean(run[k] for run in runs) for k in runs[0]}
        glbs = {}
        tex = {}
        for p in sorted((root/'assets').rglob('*')):
            if label == 'old' and 'post_jam' in p.parts:
                continue
            if p.suffix == '.glb':
                gltf,triangles,attrs = stats(p)
                glbs[p.name] = dict(triangles=triangles, bytes=p.stat().st_size,
                                    slots=len(gltf['materials']), attributes=attrs)
            if p.suffix in ('.png','.jpg','.jpeg','.webp'):
                tex[p.name] = p.stat().st_size
        result[label] = dict(runs=runs,mean=summary,
            triangles=sum(m['triangles'] for m in glbs.values()),
            texture_bytes=sum(tex.values()),models=glbs,textures=tex)
    return result


if __name__ == '__main__':
    cmd = argparse.ArgumentParser(description=__doc__)
    cmd.add_argument('archive',type=Path)
    cmd.add_argument('--root',type=Path,default=ROOT)
    args = cmd.parse_args()
    print(json.dumps(measure(args.root,args.archive),indent=2))
