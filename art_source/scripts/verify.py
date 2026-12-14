"""blender -b --factory-startup --python-exit-code 1 -P art_source/scripts/verify.py"""
from pathlib import Path
import math
import bpy

ROOT = Path(__file__).resolve().parents[2]
ASSETS = sorted(p.stem for p in (ROOT/'art_source/blender').glob('*.blend'))


def check(name, source):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if source:
        bpy.ops.wm.open_mainfile(filepath=str(ROOT/'art_source/blender'/(name+'.blend')),
                                  load_ui=False, use_scripts=False)
    else:
        bpy.ops.import_scene.gltf(filepath=str(ROOT/'assets/models/post_jam'/(name+'.glb')))
    meshes = [ob.data for ob in bpy.context.scene.objects if ob.type == 'MESH']
    assert len(meshes) == dict(studio=5, morning=11).get(name,1), name
    for mesh in meshes:
        if name in ('studio','morning') and len(mesh.polygons) == 1:
            continue
        layer = mesh.uv_layers.active
        assert layer and len(layer.uv) == len(mesh.loops), name
        uv = [p.vector[:] for p in layer.uv]
        assert all(math.isfinite(x) for point in uv for x in point)
        assert all(max(axis) - min(axis) > .1 for axis in zip(*uv))
        assert len(mesh.materials) and not mesh.validate(verbose=True), mesh.name
    images = [im for im in bpy.data.images if im.type == 'IMAGE' and im.source == 'FILE']
    assert len(images) == dict(crema=2,crema_2=2,demitasse=1,studio=3,morning=1,maple_table=2,maple_slope=2).get(name,0), images
    assert all(im.packed_file and tuple(im.size) == (1024,1024) for im in images), images
    faces = sum(len(m.loop_triangles) for m in meshes)
    print('VERIFIED', name, 'blend' if source else 'glb', faces, 'triangles',
          len(images), 'packed images', flush=True)
    return faces


for asset in ASSETS:
    original = check(asset, True)
    if asset not in ('studio','morning'):
        assert original == check(asset, False), asset
