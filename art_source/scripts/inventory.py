"""Generate docs/ART_REFERENCES.md from runtime resources. No external packages."""
from collections import defaultdict
from pathlib import Path
import re
from mesh_stats import stats, ROOT

REFS = defaultdict(list)
INLINE = []
SCENE = {}
MODELS = {}
FILES = []
CATEGORIES = {'模型与来源文件': {'.glb', '.gltf', '.blend', '.obj', '.fbx'},
              '纹理与图标': {'.png','.jpg','.jpeg','.svg','.webp','.tga','.exr','.hdr','.ktx','.dds'},
              '材质、特效、动画与其他资源': {'.tres','.res','.material','.gdshader','.gdshaderinc','.shader','.anim','.animlib','.theme'},
              '声音与字体': {'.ogg','.wav','.mp3','.ttf','.otf','.woff','.woff2','.font'}}
LINES = []


def names():
    for item in sorted(ROOT.iterdir()):
        if item.is_file():
            yield item
        if item.name in ('assets','resources','tests','scenes','scripts','art_source'):
            for path in sorted(item.rglob('*')):
                if path.is_file() and ('art_source' not in path.parts or 'blender' in path.parts):
                    yield path


def relative(path):
    return path.relative_to(ROOT).as_posix()


def scan(path):
    name = relative(path)
    FILES.append(name)
    if path.suffix == '.glb':
        g, count, attributes = stats(path)
        MODELS[name] = (count, g, attributes)
        for i, image in enumerate(g.get('images', [])):
            if 'uri' in image:
                src = path.parent / image['uri']
            else:
                label = image.get('name',str(i))
                src = path.with_name(f'{path.stem}_{label}.png')
            # The ramp reuses the table's two external textures via maple.tres.
            if path.stem == 'maple_slope':
                continue
            assert src.is_file(), src
            REFS[relative(src)].append(f'{name} · images[{i}]')
        return
    if path.suffix not in ('.tscn','.tres','.gd','.import','.godot'):
        return
    ids = {}
    body = path.read_text(encoding='utf-8-sig').splitlines()
    for n,line in enumerate(body,1):
        for target in re.findall(r'"res://([^"]+)"',line):
            if target.startswith('.godot/') or name == target+'.import':
                continue
            if (ROOT/target).is_file():
                REFS[target].append(f'{name}:{n}')
                if line.startswith('[ext_resource'):
                    ids[re.search(r'id="([^"]+)"',line)[1]] = target
        if line.startswith('[node '):
            entry = dict(re.findall(r'(\w+)="([^"]*)"',line))
            node = entry.get('parent','.').strip('.')+'/'+entry['name']
        if line.startswith('[sub_resource'):
            kind,key = re.search(r'type="([^"]+)" id="([^"]+)"',line).groups()
            if not kind.endswith('Shape3D'):
                matches = [str(k) for k,s in enumerate(body,1) if f'SubResource("{key}")' in s]
                INLINE.append((name,n,kind,key,', '.join(matches)))
        for token in re.findall(r'instance=ExtResource\("([^"]+)"\)',line):
            if token in ids and ids[token].endswith('.glb'):
                SCENE[(name,n)] = (ids[token], node.lstrip('/'))
    if name == 'tests/art_rims.gd':
        for stem in ['coffee'+str(i) for i in range(1,8)]+['foam1','foam2']:
            REFS[f'assets/materials/{stem}.glb'].append(name+' · key')


def record(target):
    refs = REFS[target]
    if target.endswith('.blend'):
        refs = ['编辑源，不参与运行时加载']
    if not refs:
        refs = ['引擎默认总线'] if target=='default_bus_layout.tres' else ['无直接引用']
    LINES.append(f'| [{target}](../{target}) | ' + '<br>'.join(refs)+' |')


def render():
    LINES.extend(['# 赛后桌面版资源引用索引', '',
        '由 [inventory.py](../art_source/scripts/inventory.py) 在项目目录逐文件生成。来源、问题、制作状态及运行时分派见[主报告](ART_OVERHAUL.md)。',
        '', '路径从项目根目录起算，冒号后为行号。索引包含测试、导入器外部材质映射和 GLB 图像槽。省略导入器对自身的记录、引擎缓存、文档、渲染留样、构建及发布文件。未直接引用的资源仍可能被全资源导出预设打包。', ''])
    for title,exts in CATEGORIES.items():
        selected = sorted(f for f in FILES if Path(f).suffix.lower() in exts)
        LINES.extend([f'## {title}（{len(selected)}）', '', '| 文件 | 当前引用 |', '| --- | --- |'])
        for f in selected:
            record(f)
        LINES.append('')
    LINES.extend(['## 直接实例化 GLB 的场景节点','', '| 文件与行号 | 节点 | GLB |','| --- | --- | --- |'])
    for (name,n),(file,node) in sorted(SCENE.items()):
        LINES.append(f'| {name}:{n} | {node} | {Path(file).name} |')
    LINES.extend(['','## GLB 内部资源','', '| 文件 | 三角面 | 材质槽 | 动画 | 顶点属性 |',
                  '| --- | ---: | --- | ---: | --- |'])
    for name,(count,g,attrs) in sorted(MODELS.items()):
        mats = ', '.join(x.get('name','(unnamed)') for x in g.get('materials', []))
        LINES.append(f'| {Path(name).name} | {count} | {mats} | {len(g.get("animations", []))} | {", ".join(attrs)} |')
    LINES.extend(['','## 场景、UI 与行为脚本','', '| 路径 | 直接引用（含测试） |', '| --- | --- |'])
    for f in sorted(FILES):
        if not f.startswith('tests/') and f.endswith(('.gd','.tscn')):
            record(f)
    LINES.extend(['','## 内置子资源','', '| 定义 | 类型 | 资源 ID | 同文件引用行 |',
                  '| --- | --- | --- | --- |'])
    for name,n,kind,key,where in INLINE:
        LINES.append(f'| {name}:{n} | {kind} | {key} | {where or "—"} |')
    (ROOT/'docs/ART_REFERENCES.md').write_bytes(('\n'.join(LINES)+'\n').encode())


if __name__=='__main__':
    for f in names():
        scan(f)
    render()
    print(len(MODELS),'GLBs,',len(SCENE),'direct instances,',len(INLINE),'subresources')
