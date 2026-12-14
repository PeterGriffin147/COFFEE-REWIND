"""Blender 5.3: blender -b --factory-startup -t 8 -P art_source/scripts/cafe.py -- all
Pass one or more group names: liquids, bakery, timber, poster. Work on a copy to keep manual edits.
"""
import sys, json, math, random
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from atelier import Form, col, pigment, reset, studio, shoot, OUT, ART, ROOT, Z
import atelier as a
import bpy
import numpy as np
from math import pi,tau,sin,cos,sqrt,exp
from mathutils import Vector, Matrix
a.DRAFT = False
a.RENDERS = ART/'renders/cafe'
a.RENDERS.mkdir(exist_ok=True,parents=True)
GROUPS = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['all']
RINGS = json.loads((ART/'scripts/footprints.json').read_text())
NAMES = ['espresso']+['espresso_'+str(i) for i in range(2,8)]+['crema','crema_2']
CREAM,TEAL,RUST,GILT='fff0cf','216260','b84728','e9a349'

def export(obj,key,proof=True):
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=str(ART/'blender'/(key+'.blend')),compress=True)
    for m in obj.data.materials:
        base=m.node_tree.nodes.get('Principled BSDF').inputs['Base Color']
        if base.is_linked and base.links[0].from_node.type in ('MIX_RGB','VERTEX_COLOR'):
            m.node_tree.links.remove(base.links[0])
    bpy.ops.export_scene.gltf(filepath=str(OUT/(key+'.glb')),export_format='GLB',use_selection=True,
        use_active_scene=True,export_yup=True,export_animations=False,export_texcoords=True,
        export_normals=True,export_materials='EXPORT',export_vertex_color='ACTIVE',export_image_format='AUTO')
    print('MODEL',key,len(obj.data.loop_triangles),flush=True)
    if proof:
        reset()
        obj=a.reopen(key)
        dims=np.array(obj.dimensions)
        scale=2.9/max(dims)
        center=sum((Vector(x) for x in obj.bound_box),Vector())/8
        obj.scale=(scale,)*3
        obj.location=-center*scale
        obj.location.z+=dims[2]*scale*.5
        sc=studio()
        sc.cycles.samples=7
        sc.cycles.max_bounces=3
        for i,direction in enumerate([(2,-5,3.5),(-1,2,5.3)]):
            shoot(sc,key+'_'+str(i+1),direction,(0,0,dims[2]*scale*.5),5.25 if key in ("honey","carton") else 4.65,(540,416))

def liquids():
    # Preserve float32 silhouettes and normalization frames independently of exporter's vertex order.
    lines=['# Generated from the original Godot contact loops by cafe.py.', 'extends RefCounted','','const SHAPES := {']
    for k,name in zip(['coffee'+str(i) for i in range(1,8)]+['foam1','foam2'],NAMES):
        r=RINGS[k]
        lines += ['\t"'+name+'": [','\t\tVector2(%s, %s),'%(r['pos'][0],r['pos'][2]),
                  '\t\tVector2(%s, %s),'%(r['size'][0],r['size'][2])]
        lines += ['\t\tVector2(%s, %s),'%tuple(pt) for pt in r['rim']]
        lines.append('\t],')
        if name in ('espresso','crema'):
            continue
        reset()
        obj=a.liquid(k.startswith('foam'),r)
        export(obj,name)
    (ROOT/'resources/coffee/footprints.gd').write_bytes(('\n'.join(lines+['}'])+'\n').encode())

def ring(n,r,z,x=0,y=0,ry=None):
    return [(x+r*cos(i*tau/n), y+(r if ry is None else ry)*sin(i*tau/n),z) for i in range(n)]

def shape(key,rough=.43,metal=0):
    global f
    m=pigment(key+' glaze','ffffff',rough,True)
    m.node_tree.nodes.get("Principled BSDF").inputs['Metallic'].default_value=metal
    f=Form(key,[m],True)

def turn(prof,n=40,offset=0):
    rings=[ring(n,r,z+offset) for r,z,*_ in prof]
    f.loft(rings,colors=lambda i,j:prof[j][2])

def dot(x,y,z,rx,ry,rz,c,rot=0,tilt=0,n=10):
    before=len(f.pos)
    f.oval((x,y,z),(rx,ry,rz),0,n=n,steps=5,spin=rot,tilt=tilt)
    f.colors[before:]=[(*col(c),1)]*(len(f.pos)-before)

def stroke(pts,rad,c,n=8,ref=(0,0,1)):
    before=len(f.pos)
    f.pipe(pts,rad if isinstance(rad,list) else [rad]*len(pts),ref,0,n)
    f.colors[before:]=[(*col(c),1)]*(len(f.pos)-before)

def box(cx,cy,z,rx,ry,h,r,c,detail=3):
    rows=[]
    for inset,zz in [(r,z),(.29*r,z+.29*r),(0,z+r),(0,z+h-r),(.29*r,z+h-.29*r),(r,z+h)]:
        row=[]
        for k in range(4):
            for i in range(detail+1):
                q=(k+i/detail)*pi/2
                row.append((cx+(rx-r)*(1 if k in (0,3) else -1)+(r-inset*.98)*cos(q),
                            cy+(ry-r)*(1 if k<2 else -1)+(r-inset*.98)*sin(q),zz))
        rows.append(row)
    f.loft(rows,colors=lambda i,j:c)

def done(key):
    obj=f.finish()
    export(obj,key)

def bakery():
    reset()
    shape('cup-saucer',.27)
    turn([(.054,0,'b56637'),(.061,0,'bf7040'),(.064,.004,CREAM),(.064,.008,CREAM),
          (.112,.01,'f1b980'),(.164,.023,'eeb777'),(.176,.029,TEAL),(.178,.035,TEAL),
          (.175,.038,GILT),(.17,.038,CREAM),(.167,.037,CREAM),(.165,.036,TEAL),(.161,.0355,TEAL),
          (.159,.035,CREAM),(.153,.034,CREAM),(.152,.033,RUST),(.150,.033,RUST),(.149,.033,CREAM),
          (.109,.023,CREAM),(.086,.022,'eebe8d'),(.080,.022,CREAM),(.070,.022,CREAM)],56)
    done('saucer')
    reset()
    shape('utensil-spoon',.24,.54)
    gold='e9ab63'
    rows=[]
    for r,h in [(.14,0),(.4,.003),(.75,.011),(1,.024),(.997,.027),(.94,.027),(.73,.016),(.38,.008),(.15,.006)]:
        rows.append(ring(36,r*.081,h,-.157,0,r*.056))
    f.loft(rows,colors=lambda i,j:'ffda96' if j>=4 else gold)
    pts=[(-.087,.0,.019),(-.077,0,.021),(-.04,0,.018),(.03,0,.014),(.14,0,.011),(.196,0,.009),(.218,0,.008),(.233,0,.008),(.239,0,.008)]
    stroke(pts,[(r,.005) for r in (.015,.012,.009,.013,.017,.022,.021,.015,.004)],gold,12)
    dot(.185,0,.014,.029,.011,.003,TEAL)
    dot(.195,0,.017,.007,.005,.0015,GILT)
    done('spoon')
    reset()
    shape('cookie')
    rows=[]
    for r,h in [(.083,0),(.098,.004),(.103,.015),(.103,.03),(.097,.041),(.088,.044),(.079,.042),(.075,.046),(.068,.046),(.064,.042),(.05,.042)]:
        rows.append([(x*(1+.045*cos(i*tau/6)),y*(1+.045*cos(i*tau/6)),z) for i,(x,y,z) in enumerate(ring(72,r,h,ry=r*.94))])
    f.loft(rows,colors=lambda i,j:['a64c20','c86c25','e49341','ed9a44','ffc46a','f1af49','c9742a','f5aa47','ffd789','d58a3c','f9b851'][j])
    for i in range(8):
        t=tau*i/8
        dot(.038*cos(t),.038*sin(t),.042,.018,.008,.004,'ffdc84',t)
    dot(0,0,.042,.021,.021,.008,'ac3822',n=20)
    dot(-.007,-.005,.049,.005,.002,.001,'ffbe75')
    done('biscuit')
    reset()
    shape('cookie-chocolate')
    turn([(.045,0,'843921'),(.057,.006,'a25225'),(.062,.02,'c36b2f'),(.059,.038,'df8a45'),
          (.052,.05,'ec9b47'),(.034,.057,'edab56'),(.021,.059,'e29b4e')],32)
    for i in range(14):
        q=i*2.4
        r=.012+.044*(i/14)**.72
        dot(r*cos(q),r*sin(q),.058-.020*(r/.055)**3,.010,.007,.006,'582620' if i%4 else '88432a',q+.1,n=7)
    done('chip')
    reset()
    shape('croissant',.37)
    # Curved, layered laminated dough with thin honey-coloured folds.
    rows=[]
    tones=[]
    for i in range(73):
        t=i/72*2-1
        q=t*1.37
        x,y=.164*cos(q)-.094,.19*sin(q)
        fold=(abs(t)*4.3+.36)%1
        r=(.008+.103*(1-t*t)**.78)*(.79+.21*sin(fold*pi)**.42)
        rows.append([(x+r*cos(q)*cos(j*tau/22),y+r*sin(q)*cos(j*tau/22),
                      .004+r*.93*(1-sin(j*tau/22))) for j in range(22)])
        tones.append('ae4b1d' if fold<.08 else 'ffca6c' if fold<.24 else 'e28533' if fold<.8 else 'c46022')
    f.loft(rows,colors=lambda i,j:tones[j] if sin(i*tau/22)<.6 else 'cc6e2c')
    done('croissant')
    reset()
    shape('honey',.27)
    turn([(.106,0,'8e3e21'),(.128,.004,'ae501d'),(.142,.02,'bc4f1b'),(.148,.06,'eb8020'),
          (.146,.078,'f49820'),(.146,.083,TEAL),(.146,.091,TEAL),(.146,.094,CREAM),(.146,.19,CREAM),
          (.146,.194,RUST),(.146,.201,RUST),(.145,.204,'ffc438'),(.14,.226,'f6a61b'),(.108,.246,'de6a17'),
          (.105,.26,'994018'),(.122,.262,TEAL),(.128,.27,TEAL),(.128,.277,GILT),(.128,.28,TEAL),
          (.128,.299,TEAL),(.122,.31,'468376'),(.107,.313,TEAL),(.098,.313,GILT),(.095,.313,TEAL)],48)
    for side in (-1,1):
        dot(0,side*.146,.141,.054,.006,.042,RUST,n=24)
        dot(0,side*.152,.137,.025,.004,.014,GILT)
        for x in (-.013,0,.013):
            dot(x,side*.155,.137,.003,.002,.013,'582620')
        for x in (-.013,.013):
            dot(x,side*.154,.155,.011,.003,.009,CREAM)
    done('honey')
    reset()
    shape('chocolate-wrapper')
    box(0,0,0,.14,.091,.038,.008,'713027')
    for i in range(5):
        for j in range(3):
            box(i*.054-.108,j*.056-.056,.033,.025,.026,.026,.007,'592523')
    box(-.046,0,.001,.097,.095,.061,.007,TEAL)
    for x in (-.127,-.119,.029,.037):
        box(x,0,.003,.0025,.096,.060,.002,GILT)
    dot(-.044,0,.062,.051,.059,.002,CREAM,n=24)
    for i in (-1,1):
        dot(-.044+i*.013,0,.064,.011,.033,.003,RUST,.25)
    done('chocolate')
    reset()
    shape('donut-chocolate',.32)
    for glaze in (False,True):
        rows=[]
        for j in range(12 if glaze else 17):
            row=[]
            for i in range(52):
                t=i*tau/52
                q=((-0.02-.69*max(0,sin(9*t+.84*cos(4*t)))**4)*(1-j/11)+(pi+.18)*j/11 if glaze else j*tau/16)
                r=.083+(.047 if glaze else .044)*cos(q)
                row.append((r*cos(t),r*sin(t),.041+(.043 if glaze else .040)*sin(q)))
            rows.append(row)
        f.loft(rows,caps=False,colors=lambda i,j:'5a211e' if glaze else 'f39d4d')
    for i in range(29):
        q=i*2.4
        r=.083+.026*sin(9*q)
        dot(r*cos(q),r*sin(q),.041+.043*sqrt(1-((r-.083)/.047)**2),.010,.003,.003,
            [CREAM,'ffa094',GILT,'66b3a0'][i%4],q*7,n=6)
    done('donut')
    reset()
    shape('carton-small')
    box(0,0,0,.108,.108,.273,.009,CREAM)
    box(0,0,.01,.109,.109,.071,.008,TEAL)
    box(0,0,.087,.109,.109,.01,.003,GILT)
    rows=[]
    for y,z in [(.108,.267),(.108,.275),(.01,.35),(.009,.383),(.006,.39)]:
        rows.append([(-.107,-y,z),(.107,-y,z),(.107,y,z),(-.107,y,z)])
    f.loft(rows,colors=lambda i,j:TEAL if j<3 else '449587')
    for side in (-1,1):
        dot(0,side*.108,.18,.066,.005,.068,RUST,n=24)
        for d in (-1,1):
            dot(.024*d,side*.112,.18,.018,.004,.032,CREAM)
        dot(.065,side*.055,.32,.026,.016,.022,GILT)
    done('carton')
    reset()
    shape('GoldenBean',.22,.72)
    # Continuous pinched top seam, curled along the long axis.
    rows=[]
    for j in range(37):
        t=(j/36-.5)*(pi-.044)
        row=[]
        for i in range(44):
            q=i*tau/44
            seam=.19*sin(2.6*t)
            r=cos(t)
            depth=.48*exp(-((cos(q)-seam)/.17)**2)
            row.append((.5*sin(t),.335*r*cos(q),.273*r*(sin(q)-math.copysign(depth,sin(q)))))
        rows.append(row)
    f.loft(rows,colors=lambda i,j:'ffbf21')
    obj=f.finish()
    obj.data.transform(Matrix.Rotation(pi/8,4,'X'))
    export(obj,'golden_bean')


if 'all' in GROUPS or 'bakery' in GROUPS:
    bakery()
if 'all' in GROUPS or 'liquids' in GROUPS:
    liquids()

def maple():
    # Periodic annual rings with flowing cathedral figures. Coordinates follow the long grain.
    y,x=np.mgrid[0:1024,0:1024].astype(np.float32)*tau/1024
    wave=np.sin
    knots=wave(x*2+y*3+.9*wave(y*4))+wave(3*x-2*y)*.42
    v=9*y+.39*knots+.33*wave(x+4*y)+.14*wave(5*x+11*y)
    t=wave(4*v+.43*wave(v*3)+.16*wave(8*x+9*y))
    grain=.055*t-.103*np.maximum(t,0)**9+.026*wave(10*v+wave(x*7+v*4))
    grain+=.035*wave(v)+.025*wave(4*y+x+wave(y*3))+.035*wave(y*7+x*2)
    grain+=.018*wave(19*v+1.9*wave(v*2+3*x))+.012*wave(31*v+wave(x*8))
    edge=(y*4/tau+.5)%1
    grain+=np.take(np.array([-.025,.027,0.,.041]),np.floor(y*4/tau+.5).astype(int)%4)
    grain-=.21*np.exp(-(np.minimum(edge,1-edge)*104)**2)
    grain+=.069*np.exp(-((edge-.017)*144)**2)
    field=(1+grain[:,:,None]*np.array([1.,1.38,1.52]))*np.array(col('d9965f'))
    dy,dx=np.gradient(grain)
    n=np.stack((-dx*.5,-dy*1.7,np.ones_like(dx)),axis=2)
    n/=np.linalg.norm(n,axis=2,keepdims=True)
    return a.bake_image('Maple',field),a.bake_image('Pores',.5+.5*n,True)

def timber():
    reset()
    # Swept deck at true metre scale. All joints share a section, so there are no cracks.
    mat=pigment('Butterscotch maple','ffffff',.54,True,*maple())
    board=Form('Maple', [mat],True)
    path=[(0,0,0),(80,80,0),(92,91.817693,-2.0837781),(110,108.7321602,-8.2401407),
          (130,126.0526683,-18.2401407),(140,136.0526683,-18.2401407)]
    # Separate the two mesh instances only at the existing physics-body seam.
    for key,route,ox,oz in [('maple_table',path[:2],40,-.25),('maple_slope',path[1:],0,0)]:
        if key=='maple_slope':
            reset()
            mat=pigment('Butterscotch maple','ffffff',.54,True,*maple())
            board=Form('Maple',[mat],True)
        outline=[(14,-.23,'af6746'),(14,-.175,'b6734c'),(14,-.16,'ffce7c'),(14,-.118,'ffe888'),
                 (14,-.109,'cf8952'),(14,-.079,'e29f63'),(13.99,-.041,'f8c28b'),(13.96,-.011,'ffdaaa'),(13.92,0,'ffffff'),
                 (13.84,0,'ffffff'),(13.81,0,'f1bb80'),(13.79,0,'803c31'),(13.74,0,'803c31'),
                 (13.72,0,'ffe29f'),(13.67,0,'ffe29f'),(13.65,0,'ffffff'),(13.54,0,'ffffff')]
        outline+=[(-y,z,c) for y,z,c in reversed(outline)]
        base=[(-14,-.41,'904328'),(-13.975,-.475,'773124'),(-13.90,-.50,'7a3829'),(-13.8,-.50,'824832')]
        outline+=base+[(-y,z,c) for y,z,c in reversed(base)]
        # The upper surfaces follow the measured incline exactly; accumulate UV by travel distance.
        rows=[[(x-ox,y,h+z-oz) for y,z,c in outline] for u,x,h in route]
        def tex(i,j):
            y,z,c=outline[i%len(outline)]
            return (route[j][0]/18, (y+math.copysign(-z,y))/8)
        board.loft(rows,uv=tex,colors=lambda i,j:outline[i][2])
        obj=board.finish()
        # End-grain islands and hard end normals.
        for poly in obj.data.polygons[-2:]:
            poly.use_smooth=False
            for li in poly.loop_indices:
                v=obj.data.vertices[obj.data.loops[li].vertex_index].co
                obj.data.uv_layers.active.data[li].uv=(v.y/12,v.z*.6)
        for poly in obj.data.polygons:
            if poly.normal.z>.80:
                poly.use_smooth=False
        export(obj,key,False)
        reset()
        obj=a.reopen(key)
        sc=studio()
        sc.cycles.samples=10
        obj.scale=(.32,)*3
        obj.location=(0,0,1) if ox else (-35,0,7)
        sc.objects['Studio sweep'].hide_render=True
        pos=Vector((0,0,1)) if ox else Vector((-.2,0,4.3))
        for lamp in [o for o in sc.objects if o.type=='LIGHT']:
            lamp.location*=4
            lamp.location.z+=pos.z
            lamp.data.energy*=16
            lamp.data.size*=4
            lamp.data.size_y*=4
        for i,(direction,focus,width) in enumerate([((-.1,-4,5),pos,33),
                ((-1,-4,2),pos+Vector((0,-4.3,0)),5.4)]):
            shoot(sc,key+'_'+str(i+1),direction,focus,width,(720,420),True)

if 'all' in GROUPS or 'timber' in GROUPS:
    timber()


def poster():
    reset()
    sc=studio()
    sc.cycles.samples=40
    sc.objects['Studio sweep'].data.materials[0]=pigment('Oat paper','f7c993',.85)
    def place(key,s,loc,r=0,tilt=0,bank=0):
        o=a.reopen(key)
        o.location=loc
        o.rotation_euler=(tilt,bank,r)
        o.scale=(s,)*3
        return o
    place('saucer',10.8,(2.7,1.0,0))
    place('demitasse',12.5,(2.58,.98,.237),-1.36)
    place('espresso',2.39,(1.32,-1,.114),-.95).scale.z=.36
    place('macchiato',1.38,(1.06,-1.13,.106),pi/2+.18)
    place('biscuit',7.45,(4.29,-.88,0),-.35)
    place('chip',7,(4.62,-1.46,.06),-.2,.17)
    place('golden_bean',.82,(.06,.73,2.29),.56,.84,.11)
    place('golden_bean',.58,(4.89,.53,2.42),-.67,.58,-.16)
    place('golden_bean',.52,(3.4,-2.16,.23),-.51,.16)
    place('golden_bean',.37,(-1.12,-1.68,.12),.82,.25)
    target=Vector((0,0,1.19))
    sc.camera.data.type='ORTHO'
    sc.camera.data.ortho_scale=12.1
    sc.camera.location=target+Vector((0,-12,6.7))
    sc.camera.rotation_euler=(target-sc.camera.location).to_track_quat('-Z','Y').to_euler()
    sc.render.resolution_x,sc.render.resolution_y=1920,1080
    sc.render.resolution_percentage=100
    tex=ROOT/'assets/textures/post_jam'
    tex.mkdir(exist_ok=True,parents=True)
    sc.render.filepath=str(tex/'morning.png')
    bpy.ops.wm.save_as_mainfile(filepath=str(ART/'blender/morning.blend'),compress=True)
    bpy.ops.render.render(write_still=True)

if 'all' in GROUPS or 'poster' in GROUPS:
    poster()
