"""Build the four Coffee Rewind pilot assets in an empty Blender 5.3 process.
Run from the repository root: blender -b -t 8 --factory-startup --python-exit-code 1 -P art_source/scripts/atelier.py -- draft
Other modes: build (model + GLB only), review (reopen sources), final (both).
"""
import bpy, json, math, sys, random
import numpy as np
from math import sin, cos, exp, pi, tau, sqrt, atan2
from mathutils import Vector, Matrix
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT/'art_source'
OUT = ROOT/'assets/models/post_jam'
RENDERS = ART/'renders'
TMP = ROOT/'build/art_qa'
for folder in (OUT, ART/'blender', RENDERS, TMP):
    folder.mkdir(exist_ok=True, parents=True)
ARGS = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['final']
MODE = ARGS[0]
DRAFT = MODE == 'draft'
RIMS = json.loads((ART/'scripts/rims.json').read_text())
NAMES = ('macchiato', 'espresso', 'crema', 'demitasse')
Z = Vector((0,0,1))


def linear(c):
    return c / 12.92 if c <= .04045 else ((c+.055)/1.055)**2.4


def col(value):
    if isinstance(value, str):
        return tuple(linear(int(value[i:i+2], 16) / 255) for i in (0,2,4))
    return tuple(value)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.preferences.filepaths.file_preview_type = 'NONE'
    bpy.context.scene.unit_settings.system = 'METRIC'


def pigment(name, rgb, rough=.34, paint=False, tex=None, normal=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = m.use_backface_culling = True
    m.diffuse_color = (*col(rgb),1)
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = m.diffuse_color
    p.inputs['Roughness'].default_value = m.roughness = rough
    nodes, links = m.node_tree.nodes, m.node_tree.links
    if paint:
        attr = nodes.new('ShaderNodeVertexColor')
        attr.layer_name = 'Glaze'
        attr.location = (-580,240)
        mix = nodes.new('ShaderNodeMixRGB')
        mix.blend_type = 'MULTIPLY'
        mix.inputs[0].default_value = 1
        mix.inputs[1].default_value = m.diffuse_color
        mix.location = (-325,240)
        links.new(attr.outputs[0], mix.inputs[2])
        links.new(mix.outputs[0], p.inputs['Base Color'])
    if tex:
        t = nodes.new('ShaderNodeTexImage')
        t.image, t.location = tex, (-490,300)
        links.new(t.outputs[0], p.inputs['Base Color'])
    if normal:
        t = nodes.new('ShaderNodeTexImage')
        t.image, t.location = normal, (-630,-30)
        n = nodes.new('ShaderNodeNormalMap')
        n.location = (-290,-30)
        links.new(t.outputs[0], n.inputs['Color'])
        links.new(n.outputs[0], p.inputs['Normal'])
    return m


def bake_image(name, field, normal=False):
    # Sample the analytic material in UV space. Pack the resulting sRGB or data PNG in the source.
    h,w = field.shape[:2]
    pixels = np.ones((h,w,4),np.float32)
    pixels[:,:,:3] = np.clip(field,0,1)
    # Blender's byte buffer takes encoded channel values; data maps stay linear.
    if not normal:
        rgb = pixels[:,:,:3]
        rgb[:] = np.where(rgb<=.0031308, rgb*12.92, 1.055*rgb**(1/2.4)-.055)
    im = bpy.data.images.new(name,w,h,alpha=False, is_data=normal)
    im.colorspace_settings.name = 'Non-Color' if normal else 'sRGB'
    im.pixels.foreach_set(pixels.ravel())
    im.update()
    im.filepath_raw = str(TMP/(name+'.png'))
    im.file_format = 'PNG'
    im.save()
    im.pack()
    im.filepath_raw = '//' + name + '.png'
    return im


class Form:
    """A single welded surface per profile. UV seams live on loops, never in the silhouette."""
    def __init__(self, name, materials, tinted=False):
        self.name = name
        self.materials = materials
        self.tinted = tinted
        self.pos, self.faces, self.uv, self.indices, self.colors = [], [], [], [], []

    def face(self, ids, uv, material):
        self.faces.append(ids)
        self.indices.append(material)
        self.uv.extend(uv)

    def loft(self, rows, mat=0, colors=None, uv=None, caps=True, band=None):
        n, m = len(rows[0]),len(rows)
        start = len(self.pos)
        for j, row in enumerate(rows):
            self.pos.extend(row)
            for i in range(n):
                self.colors.append((*col(colors(i,j) if colors else (1,1,1)),1))
        def at(i,j):
            return start+j*n+i%n
        def st(i,j):
            return uv(i,j) if uv else (i/n, .03+.94*j/(m-1))
        for j in range(m-1):
            for i in range(n):
                p = ((i,j),(i+1,j),(i+1,j+1),(i,j+1))
                self.face(tuple(at(*pair) for pair in p),[st(*pair) for pair in p],band(i,j) if band else mat)
        if caps:
            for j in (0,m-1):
                ids = list(range(n))
                if j==0:
                    ids.reverse()
                self.face([at(i,j) for i in ids],[st(i,j) if uv else
                    (.5+.011*cos(tau*i/n),.015+.011*sin(tau*i/n)) for i in ids],mat)

    def oval(self, center, axes, mat, n=16, steps=9, tilt=0.0, spin=0.0):
        center = Vector(center)
        rot = Matrix.Rotation(spin,3,'Z') @ Matrix.Rotation(tilt,3,'X')
        rings = []
        for j in range(steps+1):
            a = (j/steps-.5)*(pi-.19)
            rings.append([center+rot@Vector((axes[0]*cos(a)*cos(tau*i/n),
                axes[1]*cos(a)*sin(tau*i/n),axes[2]*sin(a))) for i in range(n)])
        self.loft(rings,mat)

    def pipe(self, points, radii, ref, mat, n=10, uv=None):
        points = [Vector(p) for p in points]
        rings = []
        for j,p in enumerate(points):
            tangent = (points[min(j+1,len(points)-1)]-points[max(0,j-1)]).normalized()
            x = tangent.cross(Vector(ref)).normalized()
            y = tangent.cross(x)
            rx,ry = radii[j] if isinstance(radii[j],tuple) else (radii[j],radii[j])
            rings.append([p+x*(rx*cos(i*tau/n))+y*(ry*sin(i*tau/n)) for i in range(n)])
        self.loft(rings,mat,uv=uv)

    def finish(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.pos, [], self.faces)
        mesh.update()
        assert len(mesh.loops) == len(self.uv)
        layer = mesh.uv_layers.new(name='StudioUV')
        layer.data.foreach_set('uv',np.asarray(self.uv,dtype='f').ravel())
        if self.tinted:
            attr = mesh.color_attributes.new(name='Glaze',type='FLOAT_COLOR',domain='POINT')
            attr.data.foreach_set('color',np.asarray(self.colors,dtype='f').ravel())
        for mat in self.materials:
            mesh.materials.append(mat)
        for p,k in zip(mesh.polygons,self.indices):
            p.material_index = k
            p.use_smooth = True
        obj = bpy.data.objects.new(self.name,mesh)
        bpy.context.collection.objects.link(obj)
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        return obj


def macchiato():
    # Face -Y while sculpting, turn to the existing player's -X asset axis on export.
    f = Form('Macchiato',[
        pigment('Chestnut gel','9b5035',.24,True),
        pigment('Espresso eyes','281020',.25),
        pigment('Milk glass','fff1ce',.25),
        pigment('Peach','ff8967',.38),
        pigment('Honey','f7b568',.31)],True)
    # Height, radius, lateral shift, scallop, multiply colour.
    profile = [
        (.000,.665, .000,.115,'8e5447'),(.009,.785, .000,.106,'aa6452'),
        (.038,.872, .000,.093,'eb9462'),(.099,.929,.003,.075,'ffdf91'),
        (.172,.958,.005,.052,'ffedaa'),(.248,.963,.004,.030,'ffe8c5'),
        (.335,.957,.001,.014,'fff3ef'),(.435,.930,-.004,.006,'fffbff'),
        (.55,.884,-.010,0,'ffffff'),(.66,.822,-.019,0,'fff9f4'),
        (.76,.74,-.029,0,'fff8ee'),(.854,.628,-.037,0,'fff9f6'),
        (.931,.508,-.044,0,'fff0ea'),(.986,.376,-.048,0,'ffefda'),
        (1.019,.272,-.049,0,'ffedd1'),(1.042,.195,-.046,0,'fff3dc'),
        (1.071,.149,-.039,0,'fff9d0'),(1.108,.117,-.018,0,'fffada'),
        (1.155,.094,.022,0,'ffedcd'),(1.195,.076,.076,0,'ffeccc'),
        (1.226,.052,.132,0,'fff4db'),(1.239,.030,.160,0,'fff7ee'),
        (1.243,.013,.174,0,'fff9dd')]
    n = 56
    def skin(j,a):
        z,r,x,l,_ = profile[j]
        r *= 1+l*(.83*cos(6*a+.55)+.24*sin(3*a+1.0))+.012*cos(3*a-.31)
        return Vector((x+r*cos(a),.92*r*sin(a)+.045*z*z,z+.009*sin(3*a)*sin(z*2.5)))
    rows = [[skin(j,tau*i/n) for i in range(n)] for j in range(len(profile))]
    f.loft(rows,colors=lambda i,j:profile[j][4])
    # Paint follows the dome in azimuth and height, so the cheeks stay flush on turns.
    def on(a,z,lift=.007):
        j = next(k for k in range(len(profile)-1) if profile[k+1][0]>=z)
        t = (z-profile[j][0])/(profile[j+1][0]-profile[j][0])
        angle = a-pi/2
        p = skin(j,angle).lerp(skin(j+1,angle),t)
        return p + Vector((sin(a),-cos(a),.38))*lift
    def dot(a,z,w,h,k,slant=0):
        rings = []
        for s in (.045,.55,.91,1.0):
            points = []
            for i in range(20):
                x,y = cos(tau*i/20)*s,sin(tau*i/20)*s
                points.append(on(a+w*x,z+h*y+slant*x,.005+.010*(1-s*s)))
            rings.append(points)
        # Concentric ring winding for outward-facing paint.
        f.loft(rings[::-1],k,caps=False)
        f.face(list(range(len(f.pos)-20,len(f.pos))),[(.5+.01*cos(tau*i/20),.5+.01*sin(tau*i/20)) for i in range(20)],k)
    for side in (-1,1):
        a = side*.402
        p = on(a,.535,.004)
        f.oval(p,(.098,.051,.141),1,22,12,-.39,a)
        for dx,dy,sz in [(-.024,.065,.031),(.029,-.042,.014)]:
            f.oval(p+Matrix.Rotation(a,3,'Z') @ Matrix.Rotation(-.39,3,'X') @ Vector((dx,-.047,dy)),
                   (sz,.009,sz),2,12,6,-.39,a)
        dot(side*.615,.372,.112,.046,3,.008*side)
        dot(side*.743,.445,.024,.018,4)
        dot(side*.81,.4,.016,.013,4)
    pts = [on(t*.113,.406+.044*t*t,.010) for t in np.linspace(-1,1,17)]
    f.pipe(pts,[.019]*len(pts),(0,1,0),1)
    for p in (pts[0],pts[-1]):
        f.oval(p,(.019,.019,.019),1,10,5)
    dot(-.61,.842,.155,.055,2,.026)
    dot(-.91,.75,.055,.038,2)
    dot(.78,.904,.12,.025,4,-.018)
    dot(2.38,.82,.12,.037,2,.018)
    dot(2.63,.895,.05,.027,2)
    # Small heart-shaped crema mark facing the chase camera.
    edge = []
    for i in range(40):
        a = -tau*i/40
        x = sin(a)**3
        y = (13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a))/17
        edge.append((x*.22,.65+y*.122))
    for s,k in [(1,4),(.73,2)]:
        rings = [[on(pi+x*s*r, .65+(z-.65)*s*r,.009+.007*(k==2)) for x,z in edge]
                 for r in (1,.7,.4,.05)]
        f.loft(rings,k,caps=False)
        f.face(list(range(len(f.pos)-40,len(f.pos))),[(.5+.01*cos(tau*i/40),.5+.01*sin(tau*i/40)) for i in range(40)],k)
    obj = f.finish()
    obj.data.transform(Matrix.Rotation(-pi/2,4,'Z') @ Matrix.Diagonal((1,1,.94,1)))
    return obj


def glaze():
    # A potter's two-sided sprig transfer, painted on a continuous cylindrical UV.
    h,w = 512,1024
    v,u = np.mgrid[0:h,0:w].astype(np.float32)
    a = (u+.5)/w*tau
    y = (v+.5)/h
    field = np.empty((h,w,3), np.float32)
    field[:] = col('ffe9c6')
    def ink(mask,c):
        field[mask] = col(c)
    t = y+.003*np.sin(a*4.0+.45)
    ink(t<.235+.023*np.cos(14*a),'be5b40')
    ink(t<.173,'a14332')
    ink(t<.156,'c3734a')
    ink(t<.09,'804034')
    ink(abs(t-.291)<.005,'ce8758')
    ink(abs(t-.327)<.006,'dc9c62')
    ink(y>.853,'2c635f')
    ink(abs(y-.827)<.006,'c97948')
    ink(abs(y-.885)<.006,'edb872')
    ink(y>.944,'ffeac7')
    ink(y>.971,'b95b39')
    # The island above v=.98 is only the outside of the lip. Both panels read independently.
    x = ((a+pi/2)%pi-pi/2)*.48
    y = y-.563
    def oval(cx,cy,rx,ry,angle,c):
        dx,dy = x-cx,y-cy
        ink(((dx*cos(angle)+dy*sin(angle))/rx)**2+((dy*cos(angle)-dx*sin(angle))/ry)**2<1,c)
    for sign in (-1,1):
        oval(.076*sign,.107,.078,.039,sign*.37,'276161')
        oval(.112*sign,.021,.066,.032,-sign*.09,'498173')
        oval(.096*sign,-.105,.059,.024,-sign*.50,'2b6462')
        oval(.188*sign,.076,.013,.014,0,'cb7346')
        oval(.16*sign,-.065,.01,.01,0,'c37141')
        ink((abs(y-.044-.04*np.abs(x)/.121)<.004)&(abs(x)<.13)&(np.abs(x)>.024),'ffe1ab')
        ink((abs(y-.077-.033*np.abs(x)/.076)<.004)&(abs(x)<.125),'f4c68b')
    oval(0,-.022,.077,.108,-.41,'b44b32')
    oval(-.018,-.008,.066,.095,-.41,'d5693d')
    ink((abs(x+.019*np.sin(26*y)-.48*y)<.008)&(abs(y+.019)<.097),'ffdda2')
    oval(-.038,.018,.010,.025,-.34,'ffbb82')
    for xx,yy,r in [(0,.183,.033),(-.205,-.024,.029),(.205,-.024,.029),(0,-.178,.025)]:
        ink(((abs(x-xx)/r)**.7+(abs(y-yy)/r)**.7)<1,'df9051')
    # Bake occlusion down the hollow. A faint fired ring suggests the last sip.
    atlas = np.empty((1024,1024,3), np.float32)
    atlas[512:] = field
    x = np.linspace(0,1,1024)[None,:]
    f = np.linspace(0,1,512)[:,None]
    light = .32+.68*f**2 + .06*np.cos(tau*x+.6)*np.sin(pi*f)
    light -= .115*np.exp(-((f-.255)*22)**2)
    light += .08*np.exp(-((f-.175)*25)**2)
    atlas[:512] = light[:,:,None]*np.array(col('ffe0bc'))
    atlas[424:433] = col('30655e')
    atlas[417:420] = col('ce834c')
    atlas[:64] = col('ffe6bf')
    # A hand-painted dark foot on the outer sweep, bright ivory in the hollow.
    return bake_image('KilnTransfer',atlas)


def demitasse():
    f = Form('cup',[pigment('Painted stoneware','fff1d9',.31,tex=glaze())])
    n = 48
    # At the angle of the original landmark, two rings touch the table on paired vertices.
    def contact(z):
        return (.82600172+1.14722462*z)/sqrt(3.80156797**2+9.17779694**2)/cos(pi/n)
    profile = [(.045,.004),(.056,.0039),(.059,.0005),(.062,0),(.067,0),(.070,.001),
       (.071,.006),(.073,.011),(.079,.015),(.0839,.020),(contact(.029),.029),
       (.0872,.038),(.088,.057),(.09,.083),(.0925,.113),(.095,.144),(.0975,.167),
       (.100,.181),(.1037,.187),(contact(.193),.193),(.105,.197),(.103,.199),
       (.100,.200),(.097,.1995),(.0945,.198),(.093,.195),(.092,.19),
       (.090,.17),(.087,.144),(.084,.111),(.081,.078),(.079,.058),(.077,.047),
       (.073,.035),(.067,.029),(.057,.023),(.043,.020),(.022,.019)]
    # A slightly taller rolled rim meets the centre of the existing spill at z=201 mm.
    profile = [(contact(.201) if j==19 else r, z+.008 if 18<=j<=26 else z)
               for j,(r,z) in enumerate(profile)]
    offset = pi/n
    rows = [[(r*cos(tau*i/n+offset),r*sin(tau*i/n+offset),z) for i in range(n)] for r,z in profile]
    f.loft(rows,0,uv=lambda i,j:(i/n,.502+.495*profile[j][1]/.208))
    # Keep the UV seam on the inner tangent of the lip.
    for j in range(24,len(profile)-1):
        for i in range(n):
            idx = (j*n+i)*4
            f.uv[idx:idx+4] = [(a/n,.47-.39*(b-24)/13) for a,b in
                               ((i,j),(i+1,j),(i+1,j+1),(i,j+1))]
    for j in [-1,-2]:
        for i in range(n):
            f.uv[j*n+i] = (.5+.03*cos(tau*i/n),(.081 if j==-1 else .52)+.003*sin(tau*i/n))
    # Flattened C-shaped strap, thickening at both joins.
    control = [(.090,.155),(.122,.175),(.174,.16),(.162,.120),
               (.155,.080),(.118,.060),(.080,.055)]
    path = []
    for k in range(2):
        a,b,c,d = (Vector(x) for x in control[3*k:3*k+4])
        for j in range(12+int(k==1)):
            t = j/12
            y,z = (1-t)**3*a+3*t*(1-t)**2*b+3*t*t*(1-t)*c+t**3*d
            path.append((0,y,z))
    radii = [(.0133+.005*abs(2*i/24-1)**7,.015+.007*abs(2*i/24-1)**6) for i in range(25)]
    f.pipe(path,radii,(1,0,0),0,12,uv=lambda i,j:(i/12,.005+.05*j/24))
    return f.finish()


def smooth(ring,steps):
    for i in range(steps):
        ring = (np.roll(ring,1,0)+ring*2+np.roll(ring,-1,0))*.25
    return ring


def foam_maps(ring):
    # UV bake of a distribution of polydisperse capillary bubbles, with a quiet central area.
    n = 1024
    v,u = np.mgrid[0:n,0:n].astype(np.float32)
    u,v = (u+.5)/n,(v+.5)/n
    field = np.zeros((n,n,3),np.float32)
    field[:] = col('d1b894')
    field *= (1+.036*np.sin(18*u-7*v)+.021*np.cos(19*v+8*u)+.02*np.sin(39*u-28*v))[:,:,None]
    height = .0009*np.sin(39*u-28*v)+.0006*np.sin(21*u+39*v)
    rng = random.Random(1214)
    centers = []
    for trial in range(6500):
        r = rng.uniform(.017,.041) if trial<115 else (.007+rng.random()**2*.016 if trial<1200 else rng.uniform(.002,.006))
        if trial%3==0:
            x,y = ring[rng.randrange(len(ring))]*rng.uniform(.78,1.04)
            x,y = x*.49+.5,y*.49+.5
        else:
            x,y = rng.uniform(.03,.97),rng.uniform(.04,.96)
        if (x-.48)**2+(y-.5)**2<.045 and rng.random()<.88:
            continue
        if any((x-p)**2+(y-q)**2<(r+s+.0015)**2 for p,q,s in centers):
            continue
        centers.append((x,y,r))
        if len(centers)>1100:
            break
        def section(a):
            return slice(max(0,int(n*(a-1.4*r))),min(n,int(n*(a+1.4*r))+1))
        window = (section(y),section(x))
        xx,yy = (u[window]-x)/r,(v[window]-y)/r
        dist = np.hypot(xx,yy)
        inside = np.clip((1-dist)*10,0,1)
        ridge = np.exp(-((dist-.90)*7)**2)
        highlight = np.exp(-((xx+.36)**2+(yy-.39)**2)*20)+.76*np.exp(-((xx+.07)**2+(yy-.58)**2)*78)
        dot = np.exp(-((xx-.52)**2+(yy+.4)**2)*83)
        values = field[window]
        values *= (1-.32*np.exp(-((dist-1.0)*7)**2)+inside*(.055+.16*(-xx+yy)))[:,:,None]
        values += (.105*ridge+.43*highlight+.20*dot)[:,:,None]
        height[window] += r*(.34*np.maximum(0,1-dist**2)**1.3-.032*ridge)
    dy,dx = np.gradient(height,n**-1)
    normal = np.stack([-dx,-dy,np.ones_like(dx)],axis=2)
    normal /= np.linalg.norm(normal,axis=2,keepdims=True)
    # A separate strip keeps circular bubbles from streaking down vertical faces.
    idx = np.linspace(0,n-1,n-192).astype(int)
    field[192:] = field[idx].copy()
    normal[192:] = normal[idx].copy()
    fade = np.linspace(0,1,192,dtype=np.float32)[:,None,None]
    field[:192] = (1-fade)*np.array(col('c19169')) + fade*np.array(col('e0cdb1'))
    normal[:192] = (0,0,1)
    # Keep the partially submerged bubbles clear of the very thin return rim.
    return bake_image('CremaTint',field),bake_image('CremaRelief',.5+.5*normal,True)


def liquid(foam, record=None):
    record = record or RIMS['foam1' if foam else 'coffee1']
    pts = np.asarray([(x,-z) for x,z in reversed(record['rim'])])
    n = len(pts)
    if foam:
        alb,norm = foam_maps(pts)
        mats = [pigment('Frothed oat milk','f6dba0',.47,tex=alb,normal=norm)]
    else:
        mats = [pigment('Dark roast','673224',.245,True),pigment('Window glints','e8bc85',.33)]
    f = Form('Crema' if foam else 'Espresso',mats,True)
    # Roll the meniscus down and inward. Harmonic smoothing takes the kinks out of the underside.
    # The outer crest is the exact unmodified walkable loop. No decorative geometry crosses it.
    shape = [(.18,145,-.31,'925747'),(.46,90,-.287,'b06a49'),
        (.71,44,-.242,'d99a68'),(.88,13,-.184,'f3c596'),(.964,4,-.115,'ddaa82'),
        (.993,1,-.066,'d49363'),(.998,0,-.006,'ffcb78'),(1.,0,0.,'ffe088')]
    if not foam:
        shape += [(.976,0,-.001,'fdcc78'),(.956,0,-.002,'c49b88'),
                  (.92,0,-.002,'b4907c'),(.863,0,-.002,'cbb099'),(.72,2,-.002,'ecdfcc')]
    rows = []
    for r,steps,z,_ in shape:
        ring = smooth(pts,steps)*r
        rows.append([(x,y,z) for x,y in ring])
    def tint(i,j):
        if foam:
            return (1,1,1)
        a = tau*i/n
        c = col(shape[j][3])
        return [v*(.882+.098*cos(a-.1)+.02*cos(8*a)) for v in c]
    uv_scale = min(1., .996 / np.abs(pts).max())
    def topuv(i,j):
        x,y,_ = rows[j][i%n]
        return (.5+.49*x*uv_scale,.5+.49*y*uv_scale)
    f.loft(rows,colors=tint,uv=topuv)
    if foam:
        split = 4*6*n
        f.uv[split:] = [(u,.1875+.8125*v) for u,v in f.uv[split:]]
        for j in range(6):
            for i in range(n):
                start = (j*n+i)*4
                f.uv[start:start+4] = [(a/n,.009+.168*b/6) for a,b in
                                       ((i,j),(i+1,j),(i+1,j+1),(i,j+1))]
        for i in range(n):
            f.uv[-n*2+i] = (.5+.24*cos(tau*i/n),.031+.02*sin(tau*i/n))
    if not foam:
        # Ribbon highlights follow the turns of the edge and taper to rounded points.
        for start,count,thick,reach in [(7,13,.020,.932),(22,3,.013,.937),(40,7,.017,.91),
                                    (69,10,.011,.934),(82,3,.013,.923),(96,9,.018,.918),(110,5,.009,.923)]:
            arcs = []
            for i in range(count+1):
                p = pts[(start+i)%n]
                v = np.array([*p,-.00058])
                v[:2] *= reach
                arcs.append(v)
            left,right = [],[]
            for i,p in enumerate(arcs):
                tang = arcs[min(i+1,count)]-arcs[max(i-1,0)]
                normal = np.array([-tang[1],tang[0],0])/np.linalg.norm(tang)
                width = thick*sqrt(.006+sin(i*pi/count))*(1.-.4*i/count)
                left.append(len(f.pos))
                right.append(len(f.pos)+1)
                f.pos.extend([p+normal*width,p-normal*width])
                f.colors.extend([(1,1,1,1)]*2)
            for i in range(count):
                f.face([left[i],right[i],right[i+1],left[i+1]],
                       [(0,i/count),(1,i/count),(1,(i+1)/count),(0,(i+1)/count)],1)
    obj = f.finish()
    # Flatten normal across the top; prevent interpolation from the rolled perimeter across the cap.
    mesh = obj.data
    normals = []
    for face in mesh.polygons:
        for idx in face.loop_indices:
            vi = mesh.loops[idx].vertex_index
            v = mesh.vertices[vi]
            normal = v.normal.copy()
            if vi>=n*7:
                normal = Z
            elif vi>=n*6:
                normal = normal.lerp(Z,.60).normalized()
            normals.append(normal)
    mesh.normals_split_custom_set(normals)
    return obj


def espresso():
    return liquid(False)


def crema():
    return liquid(True)


def studio():
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 7 if DRAFT else 24
    sc.cycles.max_bounces = 5
    sc.cycles.use_denoising = True
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = .045 if DRAFT else .019
    sc.cycles.device = 'CPU'
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGB'
    sc.view_settings.view_transform = 'Khronos PBR Neutral'
    sc.view_settings.exposure = -.31
    sc.world = bpy.data.worlds.new('Vanilla softbox')
    sc.world.use_nodes = True
    back = sc.world.node_tree.nodes.get('Background')
    back.inputs[0].default_value = (.84,.87,1,1)
    back.inputs[1].default_value = .48
    # The scene collection is deliberately not exported to GLB.
    bpy.ops.mesh.primitive_plane_add(size=500, location=(0,0,-.0001))
    floor = bpy.context.object
    floor.name = 'Studio sweep'
    floor.data.materials.append(pigment('Spiced paper','d19479',.75))
    for name,loc,energy,side,width,rgb in [
         ('Key',(-3,-4,5),395,3.8,2.3,'fffaf3'),('Fill',(4,-2,3),152,4,4,'e0edff'),
         ('Ribbon',(-.5,3,3.6),310,3.4,1.2,'ffefde')]:
        lamp = bpy.data.lights.new(name,'AREA')
        lamp.energy = energy
        lamp.color = col(rgb)
        lamp.shape, lamp.size, lamp.size_y = 'RECTANGLE',side,width
        o = bpy.data.objects.new(name,lamp)
        bpy.context.collection.objects.link(o)
        o.location = loc
        o.rotation_euler = (Vector((0,0,.2))-o.location).to_track_quat('-Z','Y').to_euler()
    camera = bpy.data.objects.new('Proof',bpy.data.cameras.new('Proof'))
    bpy.context.collection.objects.link(camera)
    sc.camera = camera
    return sc


def shoot(sc, file, direction, focus, width, dims, perspective=False):
    cam = sc.camera
    cam.data.type = 'PERSP' if perspective else 'ORTHO'
    cam.data.lens = 62
    cam.data.ortho_scale = width
    cam.location = Vector(focus)+Vector(direction).normalized()*(width*62/36 if perspective else 9)
    cam.rotation_euler = (Vector(focus)-cam.location).to_track_quat('-Z','Y').to_euler()
    sc.render.resolution_x,sc.render.resolution_y = dims
    sc.render.resolution_percentage = 100
    sc.render.filepath = str((TMP if DRAFT else RENDERS)/(file+'.png'))
    bpy.ops.render.render(write_still=True)


def turntable(obj,name):
    sc = studio()
    is_liquid = name in ('espresso','crema')
    if name == 'demitasse':
        obj.scale = (6.75,)*3
        obj.rotation_euler.z = -pi/2
        target = (.19,0,.68)
        width = 2.58
    elif is_liquid:
        obj.location.z = .31
        target = (-.035,.036,.17)
        width = 2.32
    else:
        obj.rotation_euler.z = pi/2
        target = (0,0,.525)
        width = 2.53
    dims = (480,404) if DRAFT else (1000,820)
    angles = [(0,-4,1.55),(3,-3,3.5),(2,4,1.45),(.1,-.18,5.5)]
    if is_liquid:
        angles = [(0,-4,2.7),(3,-3,4.4),(1.75,4,1.2),(.0,-.001,5.5)]
    for i,direction in enumerate(angles):
        shoot(sc,name+'_'+str(i+1),direction,target,width,dims,i==2)


def build(name):
    reset()
    obj = globals()[name]()
    # Clean edit file with identity transforms, no accidental rig, cameras or lights.
    bpy.ops.wm.save_as_mainfile(filepath=str(ART/'blender'/(name+'.blend')),compress=True)
    # glTF factors and COLOR_0 multiply in the renderer. Give the exporter constants
    # instead of relying on its recognition of the Blender preview multiply node.
    plugs = []
    for m in obj.data.materials:
        tree = m.node_tree
        socket = tree.nodes.get("Principled BSDF").inputs['Base Color']
        if socket.is_linked and socket.links[0].from_node.type=='MIX_RGB':
            plugs.append((tree,socket.links[0].from_socket,socket))
            tree.links.remove(socket.links[0])
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',use_selection=True,
        use_active_scene=True,export_yup=True,export_animations=False,export_texcoords=True,
        export_normals=True,export_materials='EXPORT',export_vertex_color='ACTIVE',
        export_image_format='AUTO',export_extras=False)
    for tree,start,end in plugs:
        tree.links.new(start,end)
    print('MODEL',name,len(obj.data.loop_triangles),obj.dimensions[:],flush=True)
    if MODE!='build':
        turntable(obj,name)


def reopen(name):
    with bpy.data.libraries.load(str(ART/'blender'/(name+'.blend')),link=False) as (src,dst):
        dst.objects = list(src.objects)
    ob = dst.objects[0]
    bpy.context.collection.objects.link(ob)
    return ob


def group():
    reset()
    sc = studio()
    cup,jelly,brew,froth = [reopen(n) for n in ('demitasse','macchiato','espresso','crema')]
    cup.scale = (11.5,)*3
    cup.location = (1.30,.88,0)
    cup.rotation_euler.z = -1.24
    jelly.rotation_euler.z = pi/2+.26
    jelly.location = (-.79,-.50,.115)
    jelly.scale = (1.17,)*3
    brew.scale = (2.0,1.92,.37)
    brew.location = (-.73,-.60,.115)
    brew.rotation_euler.z = -.78
    froth.scale = (1.26,1.22,.53)
    froth.location = (1.69,-1.22,.1643)
    froth.rotation_euler.z = -.3
    if not DRAFT:
        sc.cycles.samples = 54
    shoot(sc,'style',(1.95,-9,5.25),(.35,.0,.83),7.94,(920,600) if DRAFT else (2208,1440),True)
    if not DRAFT:
        bpy.ops.wm.save_as_mainfile(filepath=str(ART/'blender'/'studio.blend'),compress=True)


if __name__ == '__main__':
    for name in NAMES:
        if len(ARGS)>1 and name not in ARGS[1:]:
            continue
        if MODE=='review':
            reset()
            turntable(reopen(name),name)
        else:
            build(name)
    if MODE!='build' and (len(ARGS)==1 or 'group' in ARGS):
        group()
