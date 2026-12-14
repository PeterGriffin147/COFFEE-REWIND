"""Read GLB structure without importing meshes, materials or images into a DCC."""
from pathlib import Path
import json, struct

ROOT = Path(__file__).resolve().parents[2]


def stats(path):
    with path.open('rb') as stream:
        magic, version, total, first, kind = struct.unpack('<4s4I', stream.read(20))
        assert magic == b'glTF' and version == 2 and total == path.stat().st_size
        gltf = json.loads(stream.read(first))
    faces = 0
    attrs = set()
    for mesh in gltf['meshes']:
        for draw in mesh['primitives']:
            assert draw.get('mode', 4) == 4
            attrs.update(draw['attributes'])
            faces += gltf['accessors'][draw.get('indices', draw['attributes']['POSITION'])]['count'] // 3
    return gltf, faces, sorted(attrs)


if __name__ == '__main__':
    total = 0
    for path in sorted((ROOT/'assets').rglob('*.glb')):
        gltf, triangles, attributes = stats(path)
        total += triangles
        print(path.name, path.stat().st_size, triangles, 'tri', len(gltf['materials']), 'mat',
              len(gltf.get('animations', [])), 'anim', ','.join(attributes))
        if path.stem in ['cup','coffee1','foam1','slime','macchiato','espresso','crema','demitasse']:
            print([(node.get('name'),node.get('scale'),node.get('rotation')) for node in gltf['nodes']])
            print([(acc['min'], acc['max']) for acc in gltf['accessors'] if acc['type']=='VEC3' and 'min' in acc][:3])
            print([mat.get('pbrMetallicRoughness',{}).get('baseColorFactor') for mat in gltf['materials']])
        if 'post_jam' in path.parts:
            assert 'TEXCOORD_0' in attributes
            assert len(gltf['meshes']) == 1 and all(not m.get('doubleSided') for m in gltf['materials'])
            assert not (gltf.get('cameras') or gltf.get('skins'))
    print('All GLBs, one each:',total,'tri')
