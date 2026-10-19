"""Reusable matte vinyl character geometry and standard-library GLB QA.

Geometry uses Blender Z-up, forward +X, lateral Y. Pass parents/materials
explicitly; import is also supported without Blender for exported GLB checks.
The primitive/sweep/hand math is extracted verbatim from Kaja r12.
"""
import math, json, struct
from pathlib import Path
try:
    import bpy, bmesh
    from mathutils import Vector, Matrix
except ModuleNotFoundError:
    bpy = None

def material(name, hex_color, rough=.56, metal=0):
    rgb = [int(hex_color[i:i+2], 16)/255 for i in (0, 2, 4)]
    rgb = [v/12.92 if v < .04045 else ((v+.055)/1.055)**2.4 for v in rgb]
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    bs = m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value = (*rgb, 1)
    bs.inputs['Roughness'].default_value = rough
    bs.inputs['Metallic'].default_value = metal
    bs.inputs['Specular IOR Level'].default_value = .14 if name == 'hair_dark_cocoa' else .24
    return m

def finish(o, name, mat, parent=None):
    o.name = name
    o.parent = parent
    o.data.materials.clear()
    o.data.materials.append(mat)
    for p in o.data.polygons:
        p.use_smooth = True
    return o

def active(o):
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o

def blob(name, pos, scale, mat, parent=None, seg=24, rings=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, location=pos)
    o = bpy.context.object
    o.scale = scale
    active(o)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, name, mat, parent)

def box(name, pos, dims, mat, bevel=.012, parent=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    o = bpy.context.object
    o.scale = dims
    active(o)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    b = o.modifiers.new('soft_edges', 'BEVEL')
    b.width = bevel
    b.segments = 4
    bpy.ops.object.modifier_apply(modifier=b.name)
    finish(o, name, mat, parent)
    # Flat panels, smoothly rounded edge loops. Weighted normals survive GLB.
    n = o.modifiers.new('panel_normals', 'WEIGHTED_NORMAL')
    n.keep_sharp = True
    bpy.ops.object.modifier_apply(modifier=n.name)
    return o

def mesh(name, verts, faces, mat, parent=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    o = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(o)
    return finish(o, name, mat, parent)

def catmull(a, b, c, d, t):
    return [.5*((2*bb)+(-aa+cc)*t+(2*aa-5*bb+4*cc-dd)*t*t+(-aa+3*bb-3*cc+dd)*t*t*t)
            for aa,bb,cc,dd in zip(a,b,c,d)]

def loft(name, control, mat, parent=None, seg=32, steps=5, ref=(0, 1, 0), power=2, vertical=False):
    """Smooth tube, analytic rings: clean material boundaries, no voxel color cuts."""
    ctrl = [list(c) for c in control]
    samples = []
    for i in range(len(ctrl)-1):
        for k in range(steps):
            samples.append(catmull(ctrl[max(i-1, 0)], ctrl[i], ctrl[i+1], ctrl[min(i+2, len(ctrl)-1)], k/steps))
    samples.append(ctrl[-1])
    verts = []
    for i, c in enumerate(samples):
        p = Vector(c[:3])
        tangent = Vector(samples[min(i+1, len(samples)-1)][:3])-Vector(samples[max(0, i-1)][:3])
        tangent.normalize()
        if vertical:
            tangent = Vector((0,0,1))
        v = Vector(ref)
        if abs(v.dot(tangent)) > .94:
            v = Vector((0,0,1)) if abs(tangent.z) < .94 else Vector((1,0,0))
        v = (v-tangent*v.dot(tangent)).normalized()
        u = v.cross(tangent).normalized()
        for j in range(seg):
            a = 2*math.pi*j/seg
            co, si = math.cos(a), math.sin(a)
            co = math.copysign(abs(co)**(2/power), co)
            si = math.copysign(abs(si)**(2/power), si)
            verts.append(tuple(p+u*co*c[3]+v*si*c[4]))
    faces = []
    for i in range(len(samples)-1):
        for j in range(seg):
            faces.append((i*seg+j, i*seg+(j+1)%seg, (i+1)*seg+(j+1)%seg, (i+1)*seg+j))
    faces += [tuple(reversed(range(seg))), tuple((len(samples)-1)*seg+j for j in range(seg))]
    return mesh(name, verts, faces, mat, parent)

def tube(name, pts, radius, mat, parent=None, seg=8, steps=4):
    return loft(name, [(*p, radius, radius) for p in pts], mat, parent, seg, steps)

def ring(name, center, r1, r2, thickness, mat, parent=None, plane='YZ', segments=40):
    # Closed torus topology: no coincident end caps at the frame's seam.
    axis_a, axis_b = {
        'YZ': ((0,1,0),(0,0,1)), 'XY': ((1,0,0),(0,1,0)),
        'XZ': ((1,0,0),(0,0,1))}[plane]
    axis_a, axis_b = Vector(axis_a), Vector(axis_b)
    normal = axis_a.cross(axis_b)
    center = Vector(center)
    verts, faces = [], []
    cross_segments = 8
    for i in range(segments):
        t = i*2*math.pi/segments
        p = center+axis_a*r1*math.cos(t)+axis_b*r2*math.sin(t)
        radial = (axis_a*math.cos(t)/r1+axis_b*math.sin(t)/r2).normalized()
        for j in range(cross_segments):
            a = j*2*math.pi/cross_segments
            verts.append(tuple(p+thickness*(normal*math.cos(a)+radial*math.sin(a))))
    for i in range(segments):
        for j in range(cross_segments):
            ni, nj = (i+1)%segments, (j+1)%cross_segments
            faces.append((i*cross_segments+j,i*cross_segments+nj,
                          ni*cross_segments+nj,ni*cross_segments+j))
    return mesh(name,verts,faces,mat,parent)

def sleeve(name, points, parent, teal, rib):
    """One continuous circular profile, monotonic taper and integral ribbed cuff."""
    first=Vector(points[0][0]); direction=(Vector(points[1][0])-first).normalized()
    control=[(*(first-direction*.045),.025,.025)]+[(*p,r,r) for p,r in points]
    o=loft(name,control,teal,parent,seg=48,steps=10)
    o.data.materials.append(rib)
    rings=(len(control)-1)*10+1
    # Last section is cuff: shallow longitudinal ribbing in the same mesh.
    for v in o.data.vertices:
        k=v.index//48
        if k>=rings-12:
            center=Vector(catmull(control[-3],control[-2],control[-1],control[-1],
                                 (k-(rings-11))/10)[:3]) if k>=rings-11 else None
            # Rib depth stays subtle; no extra torus or cuff blobs.
            if center is not None:
                delta=v.co-center
                v.co += delta.normalized()*(.0016*math.cos(2*math.pi*(v.index%48)/6))
    for f in o.data.polygons:
        if 48*(rings-12)<=f.index<48*(rings-1) or f.index==48*(rings-1)+1: f.material_index=1
    return o

def capsule(name, centers, radius, parent, skin):
    # Rounded end profiles rather than flat-ended tubes or knuckle spheres.
    a,b=Vector(centers[0]),Vector(centers[1]);d=(b-a).normalized()
    z,w=Vector(centers[-1]),Vector(centers[-2]);e=(z-w).normalized()
    ctrl=[(*(a-d*radius),.0002,.0002),(*(a-d*radius*.7),radius*.714,radius*.714),
          (*a,radius,radius)]
    ctrl += [(*p,radius,radius) for p in centers[1:]]
    ctrl += [(*(z+e*radius*.7),radius*.714,radius*.714),(*(z+e*radius),.0002,.0002)]
    return loft(name,ctrl,skin,parent,seg=20,steps=4,ref=(1,0,0))

def glove(name, palm, scale, fingers, thumb, parent, skin):
    # Palm is one broad vinyl form; four evenly spaced capsule fingers.
    o=blob(name+'_palm',palm,scale,skin,parent,seg=40,rings=24)
    parts=[o]
    for i,(path,r) in enumerate(fingers): parts.append(capsule(name+'_finger_'+str(i),path,r,parent,skin))
    parts.append(capsule(name+'_thumb',thumb,.022,parent,skin))
    # A single shallow weld makes a clean palm/finger base; channels remain open.
    bpy.ops.object.select_all(action='DESELECT')
    for part in parts:part.select_set(True)
    bpy.context.view_layer.objects.active=o;bpy.ops.object.join()
    mod=o.modifiers.new('vinyl_base_weld','REMESH');mod.mode='VOXEL'
    mod.voxel_size=.0022;mod.use_smooth_shade=True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    mod=o.modifiers.new('vinyl_surface','SMOOTH');mod.factor=.35;mod.iterations=2
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return o

def aim(o, target):
    o.rotation_euler = (Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()

def light(name, pos, energy, size, color):
    data = bpy.data.lights.new(name,'AREA')
    data.energy = energy
    data.shape = 'DISK'
    data.size = size
    data.color = color
    o = bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(o)
    o.location = pos
    aim(o,(0,0,.85))


def transformed(p, n):
    """glTF quaternion TRS, recursively applied to model-space vertices."""
    p = [a*b for a,b in zip(p,n.get('scale',[1,1,1]))]
    x,y,z,w = n.get('rotation',[0,0,0,1])
    u,v,q = p
    p = [(1-2*y*y-2*z*z)*u+(2*x*y-2*z*w)*v+(2*x*z+2*y*w)*q,
         (2*x*y+2*z*w)*u+(1-2*x*x-2*z*z)*v+(2*y*z-2*x*w)*q,
         (2*x*z-2*y*w)*u+(2*y*z+2*x*w)*v+(1-2*x*x-2*y*y)*q]
    return [a+b for a,b in zip(p,n.get('translation',[0,0,0]))]


def cross(a,b):
    return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])


def dot(a,b):
    return sum(x*y for x,y in zip(a,b))


def sub(a,b):
    return tuple(x-y for x,y in zip(a,b))


def ray_distance(origin,direction,tri):
    a,b,c=tri
    e1,e2=sub(b,a),sub(c,a)
    h=cross(direction,e2);det=dot(e1,h)
    if abs(det)<1e-12: return None
    delta=sub(origin,a);u=dot(delta,h)/det
    if not 0<=u<=1: return None
    q=cross(delta,e1);v=dot(direction,q)/det
    if v<0 or u+v>1: return None
    t=dot(e2,q)/det
    return t if t>1e-8 else None


class Solid:
    def __init__(self, faces):
        self.cells={}
        self.step=.07
        for tri in faces:
            a,b,c=tri
            determinant=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
            if abs(determinant)<1e-12: continue
            record=(a,b,c,determinant)
            lo=[math.floor(min(p[k] for p in tri)/self.step) for k in (0,1)]
            hi=[math.floor(max(p[k] for p in tri)/self.step) for k in (0,1)]
            for x in range(lo[0],hi[0]+1):
                for y in range(lo[1],hi[1]+1):
                    self.cells.setdefault((x,y),[]).append(record)

    def contains(self,p):
        # Offset avoids shared edges; coalescing hits avoids duplicate surfaces.
        x,y,z=p[0]+3.1e-8,p[1]+7.3e-8,p[2]
        hits=[]
        for a,b,c,det in self.cells.get((math.floor(x/self.step),math.floor(y/self.step)),[]):
            u=((x-a[0])*(c[1]-a[1])-(c[0]-a[0])*(y-a[1]))/det
            v=((b[0]-a[0])*(y-a[1])-(x-a[0])*(b[1]-a[1]))/det
            if u>=0 and v>=0 and u+v<=1:
                distance=a[2]+u*(b[2]-a[2])+v*(c[2]-a[2])-z
                if abs(distance)<1e-5: return False  # surface tolerance 0.01 mm
                if distance>0: hits.append(round(distance,7))
        return len(set(hits))%2==1


def surface_samples(faces):
    points=set(p for tri in faces for p in tri)
    points.update(tuple(sum(p[k] for p in tri)/3 for k in range(3)) for tri in faces)
    points.update(tuple((a[k]+b[k])/2 for k in range(3))
                  for tri in faces for a,b in zip(tri,tri[1:]+tri[:1]))
    return points


def empty(name, pos=(0,0,0), parent=None):
    o=bpy.data.objects.new(name,None)
    bpy.context.collection.objects.link(o)
    o.location=pos; o.parent=parent
    return o


def join_parts(name, objects, parent):
    """Join world-space authored parts and rebase geometry onto a rigid pivot."""
    bpy.context.view_layer.update()
    matrices={o:o.matrix_world.copy() for o in objects}
    for o in objects:
        o.parent=None; o.matrix_world=matrices[o]
    active(objects[0])
    for o in objects:o.select_set(True)
    bpy.ops.object.join()
    o=objects[0]; o.name=name
    world=o.matrix_world.copy();o.parent=parent
    o.matrix_world=world
    bpy.context.view_layer.update()
    o.data.transform(o.matrix_local)
    o.matrix_basis=Matrix.Identity(4)
    return o


def mirror_parts(objects, parent, prefix):
    """Exact lateral reflection; bake transforms and reverse winding."""
    bpy.context.view_layer.update()
    result=[]
    for o in objects:
        world=o.matrix_world.copy()
        n=bpy.data.objects.new(prefix+o.name,o.data.copy())
        bpy.context.collection.objects.link(n)
        n.data.transform(Matrix.Diagonal((1,-1,1,1))@world)
        bm=bmesh.new();bm.from_mesh(n.data)
        bmesh.ops.reverse_faces(bm,faces=list(bm.faces))
        bm.to_mesh(n.data);bm.free()
        n.parent=parent
        n.data.transform(parent.matrix_world.inverted())
        result.append(n)
    return result


def head(name, center, scale, skin, parent=None):
    """Broad skull/jaw/cheek vinyl base from Kaja's fused head construction."""
    x,y,z=center; sx,sy,sz=scale
    parts=[blob(name+'_skull',center,scale,skin,parent,seg=40,rings=24),
           blob(name+'_jaw',(x+sx*.17,y,z-sz*.34),(sx*.91,sy*.92,sz*.64),skin,parent)]
    for s in (-1,1):
        parts.append(blob(name+'_cheek',(x+sx*.62,y+s*sy*.57,z-sz*.20),
                          (sx*.40,sy*.42,sz*.39),skin,parent))
    return union(name,parts,skin,voxel=.005,ratio=.32,parent=parent)


def union(name, objects, mat, voxel=.005, ratio=.5, parent=None):
    active(objects[0])
    for o in objects:o.select_set(True)
    bpy.ops.object.join();o=objects[0]
    mod=o.modifiers.new('fused_sculpt','REMESH');mod.mode='VOXEL'
    mod.voxel_size=voxel;mod.use_smooth_shade=True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    mod=o.modifiers.new('soft_sculpt','SMOOTH');mod.factor=.65;mod.iterations=4
    bpy.ops.object.modifier_apply(modifier=mod.name)
    mod=o.modifiers.new('triangle_budget','DECIMATE');mod.ratio=ratio
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return finish(o,name,mat,parent)


def eye(name, center, white, iris, pupil, parent=None, size=.047):
    x,y,z=center
    blob(name+'_white',center,(.018,size*.74,size),white,parent,seg=24,rings=16)
    blob(name+'_iris',(x+.016,y,z),(.008,size*.43,size*.64),iris,parent,seg=20,rings=12)
    blob(name+'_pupil',(x+.023,y,z),(.005,size*.21,size*.41),pupil,parent,seg=16,rings=12)
    blob(name+'_glint',(x+.027,y-size*.13,z+size*.24),(.003,.006,.007),white,parent,seg=12,rings=8)


def hair_lock(name, path, radius, mat, parent=None):
    return capsule(name,path,radius,parent,mat)


def glasses(name, centers, mat, parent=None, radius=.052):
    for i,c in enumerate(centers):ring(name+str(i),c,radius*.78,radius,.006,mat,parent)
    a,b=centers;tube(name+'_bridge',[a,b],.005,mat,parent)


def boot(name, center, leather, rubber, lace, parent=None):
    """Broad analytic sole and rounded upper; feet authored exactly at Z=0."""
    x,y,z=center
    loft(name+'_sole',[(x+.045,y,z,.148,.099),(x+.045,y,z+.008,.162,.111),
        (x+.045,y,z+.043,.162,.111),(x+.045,y,z+.050,.153,.104)],
        rubber,parent,seg=32,steps=3,power=3.4,vertical=True)
    upper=loft(name+'_upper',[(x+.035,y,z+.046,.145,.099),(x+.035,y,z+.085,.151,.103),
        (x+.025,y,z+.125,.140,.094),(x-.017,y,z+.170,.090,.079),
        (x-.026,y,z+.225,.080,.077)],leather,parent,seg=32,steps=4,power=2.7,vertical=True)
    bpy.context.view_layer.update()
    for i in range(3):
        xx=x+.015+i*.030;pts=[]
        for j in range(9):
            yy=y-.049+j*.098/8
            hit,co,no,_=upper.ray_cast(Vector((xx,yy,z+.4)),Vector((0,0,-1)))
            if hit:pts.append(tuple(co+no*.003))
        if len(pts)>1:tube(name+'_lace',pts,.004,lace,parent,seg=8,steps=2)
    # Rounded side tread blocks visually separate work boots from sneakers.
    for side in (-1,1):
        for i in range(5):
            box(name+'_rubber_tread',(x-.085+i*.056,y+side*.107,z+.018),
                (.037,.021,.025),rubber,.004,parent)
    return upper


def trouser_leg(name, y, cloth, cuff, parent=None, hip=.69):
    loft(name,[(0,y,hip,.126,.120),(.008,y,.54,.131,.126),
        (.008,y,.38,.122,.116),(-.025,y,.23,.100,.095),(-.025,y,.19,.095,.092)],
        cloth,parent,seg=32,steps=4,power=2.3,vertical=True)
    loft(name+'_cuff',[(-.025,y,.20,.103,.100),(-.025,y,.23,.108,.104),
        (-.025,y,.26,.103,.100)],cuff,parent,seg=32,steps=3,power=2.5,vertical=True)


class GLB:
    """Minimal uncompressed GLB reader for contract and geometry regression."""
    def __init__(self,path):
        data=Path(path).read_bytes()
        assert struct.unpack_from('<4sII',data)==(b'glTF',2,len(data))
        size,kind=struct.unpack_from('<II',data,12);assert kind==0x4e4f534a
        self.doc=json.loads(data[20:20+size])
        count,kind=struct.unpack_from('<II',data,20+size);assert kind==0x004e4942
        self.binary=data[28+size:28+size+count]
        self._faces_cache={}
        self.nodes=self.doc['nodes'];self.parents={c:i for i,n in enumerate(self.nodes) for c in n.get('children',[])}
    def accessor(self,index):
        a=self.doc['accessors'][index];v=self.doc['bufferViews'][a['bufferView']]
        fmt={5126:'f',5125:'I',5123:'H',5121:'B'}[a['componentType']]
        width={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        size=struct.calcsize(fmt)*width;stride=v.get('byteStride',size)
        offset=v.get('byteOffset',0)+a.get('byteOffset',0)
        return [struct.unpack_from('<'+fmt*width,self.binary,offset+i*stride) for i in range(a['count'])]
    def index(self,name):return next(i for i,n in enumerate(self.nodes) if n['name']==name)
    def world(self,p,i):
        while True:
            p=transformed(p,self.nodes[i])
            if i not in self.parents:return tuple(p)
            i=self.parents[i]
    def faces(self,name,materials=None):
        key=(name,tuple(materials) if materials is not None else None)
        if key in self._faces_cache:return self._faces_cache[key]
        i=self.index(name);out=[]
        for p in self.doc['meshes'][self.nodes[i]['mesh']]['primitives']:
            mat=self.doc['materials'][p['material']]['name']
            if materials is not None and mat not in materials:continue
            points=[self.world(v,i) for v in self.accessor(p['attributes']['POSITION'])]
            ids=[v[0] for v in self.accessor(p['indices'])]
            out.extend(tuple(points[j] for j in ids[k:k+3]) for k in range(0,len(ids),3))
        self._faces_cache[key]=out
        return out
    def bounds(self,name=None):
        points=[p for n in self.nodes if 'mesh' in n and (name is None or n['name']==name)
                for t in self.faces(n['name']) for p in t]
        return [[min(p[k] for p in points) for k in range(3)],[max(p[k] for p in points) for k in range(3)]]


def mirrored_surface_error(left, right, tolerance=1e-6):
    """Match reflected vertices spatially, then compare actual triangle topology.

Avoid decimal rounding boundary artifacts from float32 pivot rebasing.
"""
    from itertools import product
    points=sorted(set(p for t in left for p in t));lookup={p:i for i,p in enumerate(points)}
    grid={}
    def cell(p):return tuple(math.floor(x/tolerance) for x in p)
    for p,i in lookup.items():grid.setdefault(cell(p),[]).append((p,i))
    mapping={};error=0
    for p in set(p for t in right for p in t):
        reflected=(p[0],p[1],-p[2]);key=cell(reflected)
        candidates=[(q,i) for offset in product((-1,0,1),repeat=3)
                    for q,i in grid.get(tuple(a+b for a,b in zip(key,offset)),[])]
        assert candidates,('No mirror vertex',p)
        distance,i=min((max(abs(a-b) for a,b in zip(reflected,q)),i) for q,i in candidates)
        assert distance<tolerance,('Mirror vertex error',distance)
        error=max(error,distance);mapping[p]=i
    assert sorted(tuple(sorted(lookup[p] for p in t)) for t in left)==sorted(tuple(sorted(mapping[p] for p in t)) for t in right),'Mirror triangle topology differs'
    return error


def bind_parent(parent):
    """Legacy default-parent adapter, preserving explicit positional overrides.

    Used by the frozen Kaja builder; new builders pass parents explicitly.
    Clone only the function defaults, leaving its geometry code unchanged.
    """
    import types
    bound={}
    for name in ('finish','blob','box','mesh','loft','tube','ring'):
        fn=globals()[name]
        keys=fn.__code__.co_varnames[fn.__code__.co_argcount-len(fn.__defaults__):fn.__code__.co_argcount]
        defaults=tuple(parent if k=='parent' else v for k,v in zip(keys,fn.__defaults__))
        bound[name]=types.FunctionType(fn.__code__,fn.__globals__,name,defaults)
    return bound


# Additive village helpers. The frozen Kaja/Milan functions above stay verbatim.
def budget(o, ratio):
    active(o)
    mod=o.modifiers.new('vinyl_budget','DECIMATE')
    mod.ratio=ratio;mod.delimit={'MATERIAL'}
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return o


def sneaker(name, center, white, sole, accent, parent=None):
    """Round high-top with an analytic, shared-vertex toe color boundary."""
    x,y,z=center
    loft(name+'_sole',[(x+.04,y,z,.15,.105),(x+.04,y,z+.009,.166,.113),
         (x+.04,y,z+.043,.166,.113),(x+.04,y,z+.05,.155,.107)],
         sole,parent,seg=32,steps=3,power=3.2,vertical=True)
    upper=loft(name+'_upper',[(x+.035,y,z+.049,.149,.100),
         (x+.033,y,z+.090,.150,.103),(x+.020,y,z+.125,.130,.094),
         (x-.035,y,z+.17,.080,.077),(x-.035,y,z+.19,.076,.073)],
         white,parent,seg=40,steps=4,power=2.5,vertical=True)
    # Frontmost arc of the same mesh; no floating sphere toe cap.
    upper.data.materials.append(accent)
    for p in upper.data.polygons:
        if p.index<40*16 and p.index%40 in (*range(0,6),*range(34,40)):
            p.material_index=1
    for s in (-1,1):
        box(name+'_side_flash',(x+.035,y+s*.099,z+.085),(.14,.013,.037),accent,.009,parent)
    bpy.context.view_layer.update()
    for i in range(3):
        pts=[];xx=x+.015+i*.025
        for j in range(9):
            yy=y-.046+j*.092/8
            hit,co,no,_=upper.ray_cast(Vector((xx,yy,z+.4)),Vector((0,0,-1)))
            if hit:pts.append(tuple(co+no*.004))
        if len(pts)>1:tube(name+'_lace',pts,.006,white,parent,seg=8,steps=2)
    return upper


def open_garment(name, controls, mat, parent=None, thickness=.016, segments=40):
    """Continuous open-front shell with closed thickness and softly changing gap.

    Controls are (z, rx, ry, gap radians, center x). Forward is +X.
    """
    samples=[]
    for i in range(len(controls)-1):
        for k in range(4):
            samples.append(catmull(controls[max(0,i-1)],controls[i],
                controls[i+1],controls[min(i+2,len(controls)-1)],k/4))
    samples.append(controls[-1]);stride=segments+1;block=len(samples)*stride
    verts=[]
    for inner in (False,True):
        for z,rx,ry,gap,cx in samples:
            for j in range(stride):
                a=gap+(2*math.pi-2*gap)*j/segments
                verts.append((cx+(rx-thickness*inner)*math.cos(a),
                              (ry-thickness*inner)*math.sin(a),z))
    faces=[]
    for wall in (0,1):
        for i in range(len(samples)-1):
            for j in range(segments):
                a=wall*block+i*stride+j
                q=(a,a+1,a+stride+1,a+stride)
                faces.append(q if wall else tuple(reversed(q)))
    for i in range(len(samples)-1):
        for j in (0,segments):
            a=i*stride+j;b=a+stride
            faces.append((a,b,b+block,a+block) if j==0 else (a+block,b+block,b,a))
    for i in (0,len(samples)-1):
        for j in range(segments):
            a=i*stride+j
            faces.append((a,a+block,a+block+1,a+1) if i==0 else (a+1,a+block+1,a+block,a))
    return mesh(name,verts,faces,mat,parent)


def split_skirt(name, controls, mat, left_pivot, right_pivot, parent=None):
    """Split a closed analytic skirt along Y=0 into independent leg children.

    Each half includes a cap on the split plane. Triangulate before reflection.
    Geometry is authored in world coordinates and rebased by join_parts.
    """
    full=loft(name,controls,mat,parent,seg=48,steps=5,vertical=True)
    bm=bmesh.new();bm.from_mesh(full.data)
    bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
        dist=1e-7,plane_co=(0,0,0),plane_no=(0,1,0),clear_outer=True)
    edges=[e for e in bm.edges if e.is_boundary]
    if edges:bmesh.ops.holes_fill(bm,edges=edges,sides=0)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bm.to_mesh(full.data);bm.free()
    left=join_parts(name+'_L',[full],left_pivot)
    right=mirror_parts([left],right_pivot,'Mirror_')[0];right.name=name+'_R'
    return left,right


def shotgun(pivot, wood, iron, brass, parent=None):
    """Break-action NPC gun. Independent stock/barrel with runtime-compatible origins.

    World-authored at pivot, then rebased. Stock origin X=.45. Barrel origin
    X=.95 = hinge .62 + runtime .33. Foreend, bores and sights hinge together.
    """
    bpy.context.view_layer.update();origin=pivot.matrix_world.translation
    def at(x,y,z):return tuple(origin+Vector((x,y,z)))
    before=set(bpy.data.objects)
    loft('Wooden_butt',[(*at(.015,0,-.055),.047,.087),
        (*at(.10,0,-.060),.044,.083),(*at(.23,0,-.04),.033,.055),
        (*at(.34,0,-.02),.024,.026),(*at(.46,0,0),.031,.038)],
        wood,parent,seg=28,steps=4,ref=(0,0,1))
    box('Butt_pad',at(.022,0,-.058),(.023,.096,.170),iron,.009,parent)
    parts=[o for o in bpy.data.objects if o not in before and o.type=='MESH']
    stock=join_parts('stock',parts,pivot)
    stock.data.transform(Matrix.Translation((-.45,0,0)));stock.location.x=.45
    before=set(bpy.data.objects)
    # Stacked two barrels; visible hollow mouths, no opaque muzzle cap.
    for z in (.027,.083):
        verts=[];faces=[];N=28
        for xx,r in ((.60,.027),(1.30,.027),(1.30,.019),(.60,.019)):
            for j in range(N):
                a=j*2*math.pi/N;verts.append(at(xx,r*math.cos(a),z+r*math.sin(a)))
        for k in range(4):
            for j in range(N):
                faces.append((k*N+j,k*N+(j+1)%N,((k+1)%4)*N+(j+1)%N,((k+1)%4)*N+j))
        mesh('Double_barrel',verts,faces,iron,parent)
    box('Foreend',at(.704,0,-.018),(.264,.087,.068),wood,.020,parent)
    box('Barrel_rib',at(.95,0,.111),(.67,.013,.009),iron,.004,parent)
    box('Front_sight',at(1.265,0,.12),(.015,.016,.024),brass,.004,parent)
    parts=[o for o in bpy.data.objects if o not in before and o.type=='MESH']
    barrel=join_parts('barrel',parts,pivot)
    barrel.data.transform(Matrix.Translation((-.95,0,0)));barrel.location.x=.95
    before=set(bpy.data.objects)
    box('Shotgun_receiver',at(.51,0,.016),(.175,.079,.114),brass,.013,parent)
    for s in (-1,1):
        blob('Hinge_pin',at(.597,s*.042,.028),(.013,.007,.013),iron,parent,seg=16,rings=10)
    ring('Trigger_guard',at(.384,0,-.095),.062,.038,.007,iron,parent,plane='XZ',segments=28)
    tube('Trigger',[at(.411,0,-.058),at(.410,0,-.088),at(.389,0,-.102)],.006,iron,parent)
    parts=[o for o in bpy.data.objects if o not in before and o.type=='MESH']
    join_parts('Shotgun_receiver_and_trigger',parts,pivot)
    return stock,barrel


def armed_vinyl_arms(root, shoulder, sleeve_mat, cuff_mat, skin, wood, iron, brass,
                     short=False, thickness=1, clean_cuffs=False, stripe_mat=None):
    """Kaja's shoulder convention and +pi/2 support-arm rest encoding.

    Both shoulders share X/Z so applying GP angle and AB angle+pi/2 preserves
    contact at all aim angles. Weapons retain their own editable named nodes.
    """
    x,sy,z=shoulder
    gp=empty('GunPivot',(x,-sy,z),root);ab=empty('ArmB',(x,sy,z),root)
    def pt(a,b,c):return (x+a,b,z+c)
    before=set(bpy.data.objects)
    points=[(pt(0,-sy,0),.105*thickness),(pt(.06,-sy-.06,-.115),.102*thickness),
            (pt(.16,-sy-.07,-.230),.093*thickness),
            (pt(.245,-sy-.06,-.215),.081*thickness),(pt(.315,-sy-.025,-.135),.062*thickness)]
    firing_stripes=None
    if short:
        budget(sleeve('Firing_short_sleeve',points[:3],root,sleeve_mat,sleeve_mat),.24)
        loft('Firing_bare_forearm',[(*p,r,r) for p,r in points[2:]],skin,root,seg=28,steps=4)
    elif stripe_mat:firing_stripes=striped_sweep('Firing_striped_sleeve',points,sleeve_mat,stripe_mat,root)
    else:budget(sleeve('Firing_sleeve',points,root,sleeve_mat,sleeve_mat if clean_cuffs else cuff_mat),.24)
    firing_cuff=None
    if clean_cuffs and not short:
        wrist=Vector(points[-1][0]);direction=(wrist-Vector(points[-2][0])).normalized()
        firing_cuff=loft('Firing_cuff',[( *(wrist-direction*.046),.068,.068),
            (*(wrist-direction*.022),.068,.068),(*(wrist+direction*.006),.064,.064)],cuff_mat,root,seg=32,steps=3)
    fingers=[]
    for i in range(3):
        zz=-.13-i*.032
        fingers.append(([pt(.354,-sy-.055,zz),pt(.397,-sy-.028,zz-.002),
                         pt(.387,-sy+.016,zz+.008)],.018))
    fingers.insert(0,([pt(.360,-sy-.065,-.091),pt(.444,-sy-.047,-.067),pt(.472,-sy-.008,-.077)],.017))
    hand=glove('Firing_hand',pt(.321,-sy-.047,-.149),(.061,.049,.075),fingers,
        [pt(.295,-sy-.012,-.116),pt(.325,-sy+.027,-.055),pt(.372,-sy+.012,-.033)],root,skin)
    budget(hand,.20)
    join_parts('Firing_arm_and_hand',[o for o in bpy.data.objects if o not in before and o.type=='MESH' and o not in (firing_cuff,firing_stripes)],gp)
    if firing_stripes:join_parts('Firing_striped_sleeve',[firing_stripes],gp)
    if firing_cuff:join_parts('Firing_cuff',[firing_cuff],gp)
    before=set(bpy.data.objects)
    points=[(pt(0,sy,0),.103*thickness),(pt(.08,sy+.036,-.12),.098*thickness),
            (pt(.225,sy+.020,-.252),.085*thickness),
            (pt(.445,.14,-.222),.075*thickness),(pt(.640,-sy+.055,-.11),.059*thickness)]
    support_stripes=None
    if short:
        budget(sleeve('Support_short_sleeve',points[:3],root,sleeve_mat,sleeve_mat),.24)
        loft('Support_bare_forearm',[(*p,r,r) for p,r in points[2:]],skin,root,seg=28,steps=4)
    elif stripe_mat:support_stripes=striped_sweep('Support_striped_sleeve',points,sleeve_mat,stripe_mat,root)
    else:budget(sleeve('Support_sleeve',points,root,sleeve_mat,sleeve_mat if clean_cuffs else cuff_mat),.24)
    support_cuff=None
    if clean_cuffs and not short:
        wrist=Vector(points[-1][0]);direction=(wrist-Vector(points[-2][0])).normalized()
        support_cuff=loft('Support_cuff',[( *(wrist-direction*.047),.066,.066),
            (*(wrist-direction*.022),.066,.066),(*(wrist+direction*.006),.062,.062)],cuff_mat,root,seg=32,steps=3)
    fingers=[]
    for i in range(4):
        xx=.616+i*.035
        fingers.append(([pt(xx,-sy-.022,-.071),pt(xx,-sy-.060,-.029),
                         pt(xx,-sy-.041,.009),pt(xx,-sy-.016,.006)],.016))
    hand=glove('Support_hand',pt(.679,-sy+.014,-.095),(.090,.055,.046),fingers,
        [pt(.620,-sy+.045,-.080),pt(.645,-sy+.057,-.024),pt(.674,-sy+.033,-.005)],root,skin)
    budget(hand,.20)
    arm=join_parts('Support_arm_and_hand',[o for o in bpy.data.objects if o not in before and o.type=='MESH' and o not in (support_cuff,support_stripes)],ab)
    arm.data.transform(Matrix.Rotation(math.pi/2,4,'Y'))
    if support_stripes:join_parts('Support_striped_sleeve',[support_stripes],ab).data.transform(Matrix.Rotation(math.pi/2,4,'Y'))
    if support_cuff:
        join_parts('Support_cuff',[support_cuff],ab).data.transform(Matrix.Rotation(math.pi/2,4,'Y'))
    shotgun(gp,wood,iron,brass,root)
    return gp,ab


def preserve_frozen_vinyl_export(path, reference):
    """Restore frozen byte ordering only after verifying regenerated geometry.

    Blender's decimator/exporter reorders triangles and unused UVs between
    processes. Texture-free frozen assets retain the archived serialization.
    Oriented triangles, nodes and materials must match; position differences
    are limited to cancellation noise <=1 nanometer before restoring bytes;
    normal differences are limited to float32 arithmetic (<=1e-6). Fail closed
    on any shape change. No remapping or normalization for newly authored assets.
    """
    a=GLB(reference);b=GLB(path)
    # Buffer/accessor layout may also deduplicate differently when order changes.
    for key in set(a.doc)|set(b.doc):
        if key not in ('buffers','bufferViews','accessors','meshes'):
            assert a.doc.get(key)==b.doc.get(key),('Frozen metadata changed',key)
    assert len(a.doc['meshes'])==len(b.doc['meshes'])
    assert not a.doc.get('textures') and not a.doc.get('images')
    def records(g,p):
        positions=g.accessor(p['attributes']['POSITION'])
        normals=g.accessor(p['attributes']['NORMAL'])
        ids=[v[0] for v in g.accessor(p['indices'])];out=[]
        for i in range(0,len(ids),3):
            indices=ids[i:i+3]
            rotations=[indices[k:]+indices[:k] for k in range(3)]
            order=min(rotations,key=lambda r:tuple(tuple(round(v,8) for v in positions[j]) for j in r))
            points=tuple(positions[j] for j in order)
            key=tuple(tuple(round(v,8) for v in p) for p in points)
            out.append((key,points,tuple(normals[j] for j in order)))
        return sorted(out)
    normal_error=0
    for m,n in zip(a.doc['meshes'],b.doc['meshes']):
        assert m['name']==n['name'] and len(m['primitives'])==len(n['primitives'])
        for p,q in zip(m['primitives'],n['primitives']):
            assert p.get('material')==q.get('material') and p.get('mode',4)==q.get('mode',4)
            assert set(p['attributes'])==set(q['attributes'])
            f=records(a,p);g=records(b,q)
            assert len(f)==len(g)
            for (uk,u,un),(vk,v,vn) in zip(f,g):
                assert uk==vk and max(abs(x-y) for p,q in zip(u,v) for x,y in zip(p,q))<=1e-9,('Frozen oriented triangle changed',m['name'])
                error=max(abs(x-y) for p,q in zip(un,vn) for x,y in zip(p,q))
                assert error<=1e-6,('Frozen normals changed',m['name'],error)
                normal_error=max(normal_error,error)
    changed=Path(path).read_bytes()!=Path(reference).read_bytes()
    if changed:Path(path).write_bytes(Path(reference).read_bytes())
    return {'serialization_restored':changed,'oriented_triangle_position_tolerance_m':1e-9,
            'max_precanonical_normal_error':normal_error,'unused_uvs_restored_from_frozen_reference':True}


def front_panel(name, controls, mat, parent=None, arc=.75, thickness=.01, segments=24):
    """Closed curved front cloth panel; controls (z, rx, ry, center_x)."""
    samples=[]
    for i in range(len(controls)-1):
        for k in range(4):samples.append(catmull(controls[max(0,i-1)],controls[i],controls[i+1],controls[min(i+2,len(controls)-1)],k/4))
    samples.append(controls[-1]);stride=segments+1;block=len(samples)*stride;verts=[]
    for inner in (False,True):
        for z,rx,ry,cx in samples:
            for j in range(stride):
                a=-arc+2*arc*j/segments
                verts.append((cx+(rx-inner*thickness)*math.cos(a),(ry-inner*thickness)*math.sin(a),z))
    faces=[]
    for wall in (0,1):
        for i in range(len(samples)-1):
            for j in range(segments):
                a=wall*block+i*stride+j;q=(a,a+1,a+stride+1,a+stride)
                faces.append(q if wall else tuple(reversed(q)))
    for i in range(len(samples)-1):
        for j in (0,segments):
            a=i*stride+j;b=a+stride
            faces.append((a,b,b+block,a+block) if j==0 else (a+block,b+block,b,a))
    for i in (0,len(samples)-1):
        for j in range(segments):
            a=i*stride+j
            faces.append((a,a+block,a+block+1,a+1) if i==0 else (a+1,a+block+1,a+block,a))
    return mesh(name,verts,faces,mat,parent)


def split_panel(o,left_pivot,right_pivot,name):
    """Bisection/capping and triangulated reflection for lower cloth panels."""
    bm=bmesh.new();bm.from_mesh(o.data)
    bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),dist=1e-7,
        plane_co=(0,0,0),plane_no=(0,1,0),clear_outer=True)
    bmesh.ops.holes_fill(bm,edges=[e for e in bm.edges if e.is_boundary],sides=0)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bm.to_mesh(o.data);bm.free()
    left=join_parts(name+'_L',[o],left_pivot)
    right=mirror_parts([left],right_pivot,'Mirror_')[0];right.name=name+'_R'
    return left,right


def hollow_roller(name, center, axis, length, outer, inner, mat, parent=None, segments=24):
    """Open annular cylinder; blue curler ends retain an actual hollow bore."""
    a=Vector(axis).normalized();c=Vector(center)
    u=a.cross(Vector((0,0,1)))
    if u.length<.01:u=a.cross(Vector((0,1,0)))
    u.normalize();v=a.cross(u)
    verts=[]
    for z,r in ((-length/2,outer),(length/2,outer),(-length/2,inner),(length/2,inner)):
        for i in range(segments):
            t=2*math.pi*i/segments
            verts.append(tuple(c+a*z+r*(u*math.cos(t)+v*math.sin(t))))
    faces=[]
    for i in range(segments):
        j=(i+1)%segments;n=segments
        faces.extend([(i,j,n+j,n+i),(2*n+i,3*n+i,3*n+j,2*n+j),
                      (i,2*n+i,2*n+j,j),(n+i,n+j,3*n+j,3*n+i)])
    return mesh(name,verts,faces,mat,parent)


def striped_sweep(name, points, base_mat, stripe_mat, parent=None, segments=32, steps=6):
    """Shared analytic rings give stripes a smooth complete circumference."""
    o=loft(name,[(*p,r,r) for p,r in points],base_mat,parent,seg=segments,steps=steps)
    o.data.materials.append(stripe_mat)
    for face in o.data.polygons:
        row=face.index//segments
        if (row//3)%2==0:face.material_index=1
    return o
