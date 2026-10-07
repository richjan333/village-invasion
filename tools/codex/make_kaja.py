"""Kája podle reference. Blender 5.2: blender -b --python tools/codex/make_kaja.py

Bez závislosti na sdíleném Blenderu a na původních generátorech.
GLB obsahuje zavěšenou ArmB; render ji staví do herní polohy míření.
"""
import bpy
import bmesh
import math
import random
import json
import sys
import hashlib
from pathlib import Path
from mathutils import Vector, Matrix

BASE = Path(__file__).resolve().parents[2]
OUT = BASE / "assets/models_codex/hero_codex.glb"
PREVIEW = BASE / "docs/codex_kaja"
ROUND = next((a.split("=",1)[1] for a in sys.argv if a.startswith("--round=")), None)
if ROUND:
    PREVIEW = PREVIEW / ROUND
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)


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


TEAL = material('jacket_teal', '1e7078')
RIB = material('jacket_rib', '246b70')
SEAM = material('jacket_seam', '286e74')
CREAM = material('shirt_cream', 'eadcc1')
SKIN = material('skin_peach', 'efa16c')
SUPPORT_FINGERS = [material('support_'+name+'_peach','efa16c')
                   for name in ('index','middle','ring','little')]
EAR = material('ear_warm', 'd8875a')
HAIR = material('hair_dark_cocoa', '241616', .66)
DENIM = material('jeans_indigo', '304977')
HEM = material('jeans_cuffs', '3d5782')
STITCH = material('denim_seam', '3b517c')
LEATHER = material('belt_dark_brown', '49302a')
BRASS = material('gun_brass', 'd9a13b', .38, .25)
ORANGE = material('walkman_orange', 'df7d27')
WHITE = material('sole_ivory', 'f1e4ce')
BLUE = material('sneaker_blue', '304977')
BLACK = material('glasses_black', '211d1c', .4)
EYE = material('eyewhite_cream', 'fff0d5')
PUPIL = material('pupilblack_dark', '241b16')
WOOD = material('gun_walnut', '784326')
WOOD_DARK = material('gun_wood_detail', '62371f')
STEEL = material('gun_blue_steel', '2a2d3a', .4, .18)
BORE = material('muzzle_inside', '11131c', .7)


def empty(name, pos=(0, 0, 0), parent=None):
    o = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(o)
    o.location = pos
    o.parent = parent
    return o


ROOT = empty('HeroCodex')


def finish(o, name, mat, parent=ROOT):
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


def blob(name, pos, scale, mat, parent=ROOT, seg=24, rings=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, location=pos)
    o = bpy.context.object
    o.scale = scale
    active(o)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, name, mat, parent)


def box(name, pos, dims, mat, bevel=.012, parent=ROOT):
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


def mesh(name, verts, faces, mat, parent=ROOT):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    o = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(o)
    return finish(o, name, mat, parent)


def catmull(a, b, c, d, t):
    return [.5*((2*bb)+(-aa+cc)*t+(2*aa-5*bb+4*cc-dd)*t*t+(-aa+3*bb-3*cc+dd)*t*t*t)
            for aa,bb,cc,dd in zip(a,b,c,d)]


def loft(name, control, mat, parent=ROOT, seg=32, steps=5, ref=(0, 1, 0), power=2, vertical=False):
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


def tube(name, pts, radius, mat, parent=ROOT, seg=8, steps=4):
    return loft(name, [(*p, radius, radius) for p in pts], mat, parent, seg, steps)


def ring(name, center, r1, r2, thickness, mat, parent=ROOT, plane='YZ', segments=40):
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


def union(name, objects, mat, voxel=.005, ratio=.5, parent=ROOT):
    """Fuse only same-material sculpt volumes; accessories have analytic borders."""
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    o = bpy.context.object
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    mod = o.modifiers.new('fused_sculpt', 'REMESH')
    mod.mode = 'VOXEL'
    mod.voxel_size = voxel
    mod.use_smooth_shade = True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    mod = o.modifiers.new('soft_sculpt', 'SMOOTH')
    mod.factor = .65
    mod.iterations = 8 if name == 'Head_peach_sculpt' else 4
    bpy.ops.object.modifier_apply(modifier=mod.name)
    mod = o.modifiers.new('triangle_budget', 'DECIMATE')
    mod.ratio = ratio
    bpy.ops.object.modifier_apply(modifier=mod.name)
    finish(o, name, mat, parent)
    return o


# The pelvis disappears inside the jacket and both hip joints.
pelvis = blob('Pelvis', (-.025, 0, .665), (.217, .253, .15), DENIM)
body_ctrl = [(-.035,0,.720,.228,.264),(-.027,0,.75,.242,.275),(-.025, 0, .79, .244, .278),
             (-.008, 0, .94, .232, .28), (.013, 0, 1.10, .195, .263),
             (.022, 0, 1.21, .153, .225), (.015, 0, 1.26, .106, .142)]
body = loft('Jacket_body', body_ctrl, TEAL, steps=4, seg=32, power=2.5, vertical=True)
body.data.materials.append(RIB)
bm=bmesh.new()
bm.from_mesh(body.data)
bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                      dist=.000001,plane_co=(0,0,.75),plane_no=(0,0,1))
for f in bm.faces:
    f.material_index=int(f.calc_center_median().z < .75)
bm.to_mesh(body.data)
bm.free()
body.data.update()
body['hem_plane_z']=.75
# A cream inset occupies the opening, with two crisp zip tapes laid on its edges.
shirt = loft('Cream_shirt', [(.20, 0, .723, .024, .050), (.229, 0, .82, .022, .048),
                          (.208, 0, .97, .023, .048), (.171, 0, 1.12, .022, .052),
                          (.137, 0, 1.205, .028, .043)], CREAM, seg=24, steps=5)
for s in (-1, 1):
    pts = [(x+.023, s*y, z) for x,y,z in [(.20,.049,.725),(.232,.049,.82),(.209,.052,.97),(.176,.057,1.10),(.143,.060,1.19)]]
    tube('Zip_binding', pts, .010, RIB)
    tube('Zip_teeth', [(x+.006,y-s*.008,z) for x,y,z in pts], .0028, BRASS, seg=6)
box('Zip_pull', (.254, -.055, .87), (.013, .015, .035), BRASS, .004)
# Hollow leather shell, ray-fitted outside the pelvis, below the jacket hem.
bpy.context.view_layer.update()
verts, faces = [], []
N = 48
for z in (.655, .680, .710):
    for clearance in (.010, .023):
        for j in range(N):
            angle = 2*math.pi*j/N
            direction = Vector((math.cos(angle), math.sin(angle), 0))
            origin = Vector((-.025, 0, z)) + direction
            hit, co, normal, _ = pelvis.ray_cast(
                pelvis.matrix_world.inverted() @ origin, -direction)
            assert hit, 'Belt must be fitted to the actual pelvis mesh'
            verts.append(tuple(pelvis.matrix_world @ co + direction*clearance))
for row in range(2):
    for shell in range(2):
        for j in range(N):
            a = row*2*N+shell*N+j
            b = row*2*N+shell*N+(j+1)%N
            face = (a,b,b+2*N,a+2*N)
            faces.append(face if shell else tuple(reversed(face)))
for row in (0,2):
    for j in range(N):
        a = row*2*N+j
        b = row*2*N+(j+1)%N
        face = (a,a+N,b+N,b)
        faces.append(face if row else tuple(reversed(face)))
mesh('Belt_shell', verts, faces, LEATHER)
box('Brass_buckle', (.227,0,.683), (.024,.091,.049), BRASS, .006)
box('Buckle_inset', (.241,0,.683), (.005,.055,.028), LEATHER, .002)
for angle in (-.88,-.52,.52,.88,2.2,-2.2):
    direction = Vector((math.cos(angle), math.sin(angle), 0))
    origin = Vector((-.025,0,.682))+direction
    hit, co, normal, _ = pelvis.ray_cast(pelvis.matrix_world.inverted() @ origin,-direction)
    o=box('Belt_loop', pelvis.matrix_world @ co+direction*.029,
          (.012,.021,.047), LEATHER, .003)
    o.rotation_euler.z=angle
for s in (-1,1):
    tube('Jacket_side_seam', [(-.13,s*.244,.75),(-.125,s*.257,.91),(-.09,s*.259,1.07),(-.03,s*.245,1.19)], .0022, SEAM)
    tube('Pocket_welt', [(.09,s*.249,.83),(.135,s*.232,.88),(.159,s*.214,.92)], .007, RIB)

# Standing collar: taller rear wall hides the neck, narrow turned front ends.
collar_parts = [loft('Collar_back', [(-.078,-.16,1.235,.033,.049),(-.107,-.09,1.258,.030,.052),
                    (-.119,0,1.262,.030,.052),(-.107,.09,1.258,.030,.052),(-.078,.16,1.235,.033,.049)], TEAL, ref=(0,0,1), seg=24)]
for s in (-1,1):
    collar_parts.append(loft('Collar_lapel', [(-.078,s*.16,1.235,.033,.049),(.018,s*.163,1.244,.035,.045),
                              (.112,s*.120,1.228,.033,.035),(.159,s*.090,1.199,.021,.023)], TEAL, seg=24))
union('Padded_collar', collar_parts, TEAL, .006, .20)
blob('Neck', (.07,0,1.239), (.084,.093,.091), SKIN)

# Legs: stocky bent stance. Hip tops are completely hidden inside the pelvis.
def leg(name, side):
    hip = empty(name, (-.04, side*.155, .653), ROOT)
    knee, ankle = (.115,side*.025,.36),(-.025,side*.055,.14)
    cx, cy, _ = ankle
    ctrl = [(0,0,.72,.130,.090),(.025,0,.60,.135,.095),
            (knee[0]*.85,knee[1],.46,.120,.113),(knee[0],knee[1],.355,.114,.105),
            ((knee[0]+cx)*.5,(knee[1]+cy)*.5,.245,.105,.097),
            (cx,cy,.16,.090,.091),(cx,cy,.12,.084,.086)]
    ctrl = [(x,y,z-.653,rx*1.20,ry*1.20) for x,y,z,rx,ry in ctrl]
    jeans = loft('Jeans_'+name, ctrl, DENIM, hip, seg=40, steps=6, power=2.2, vertical=True)
    # Concealed hip insertion must fit the preserved pelvis/belt. Keep the
    # full 120% cross-section below this short transition, without changing Z.
    bpy.context.view_layer.update()
    for v in jeans.data.vertices:
        world = hip.matrix_world @ v.co
        if world.z <= .625:
            continue
        origin = Vector((-.025, 0, world.z))
        radial = world-origin
        direction = radial.normalized()
        hit, co, normal, _ = pelvis.ray_cast(
            pelvis.matrix_world.inverted() @ (origin+direction), -direction)
        assert hit
        limit = (pelvis.matrix_world @ co-origin).length-.004
        if radial.length > limit:
            weight = min(1.0, (world.z-.625)/.025)
            world = origin + direction*(radial.length*(1-weight)+limit*weight)
            v.co = hip.matrix_world.inverted() @ world
    loft('Rolled_denim_'+name, [(cx,cy,-.509,.094*1.20,.10*1.20),(cx,cy,-.478,.101*1.20,.105*1.20),(cx,cy,-.449,.095*1.20,.10*1.20)], HEM, hip, seg=32, steps=3, power=2.5)
    jeans.data.update()
    seam_points = []
    for x, z in [(0,0), (knee[0],-.275), (cx,-.474)]:
        hit, co, normal, _ = jeans.ray_cast(Vector((x,side*.5,z)), Vector((0,-side,0)))
        assert hit
        seam_points.append(tuple(co+normal*.001))
    tube('Trouser_seam', seam_points, .0022, STITCH, hip)
    # Low broad sneaker: exact shared rings at the sole/upper boundary.
    loft('Sneaker_sole', [(cx+.065,cy,-.653,.164,.089),(cx+.065,cy,-.644,.187,.111),
                         (cx+.065,cy,-.613,.190,.113),(cx+.065,cy,-.604,.181,.105)], WHITE, hip, seg=40, steps=3, power=3.3)
    upper = loft('Sneaker_upper', [
        (cx+.060,cy,-.609,.175,.100),
        (cx+.060,cy,-.576,.180,.106),
        (cx+.047,cy,-.550,.169,.103),
        (cx+.022,cy,-.532,.144,.090),
        (cx-.032,cy,-.502,.078,.070)], CREAM, hip,
        seg=40, steps=5, power=3.0, vertical=True)
    # Toe cap is a continuation of the upper loft, not a second intersecting ball.
    # Split the topology at an exact plane, then color the resulting faces.
    upper.data.materials.append(BLUE)
    bm = bmesh.new()
    bm.from_mesh(upper.data)
    bmesh.ops.bisect_plane(bm, geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                          dist=.000001, plane_co=(cx+.142,0,0), plane_no=(1,0,0))
    for f in bm.faces:
        f.material_index = int(f.calc_center_median().x > cx+.142)
    bm.to_mesh(upper.data)
    bm.free()
    upper.data.update()
    upper['toe_plane_x'] = cx+.142
    for side in (-1,1):
        verts, faces = [], []
        for row in range(4):
            for col in range(9):
                x = cx-.035+col*.018
                z = -.590+row*.009
                hit, co, normal, _ = upper.ray_cast(
                    Vector((x,cy+side*.3,z)), Vector((0,-side,0)))
                assert hit
                verts.append(tuple(co+normal*.003))
        for row in range(3):
            for col in range(8):
                k=row*9+col
                faces.append((k,k+1,k+10,k+9) if side<0 else (k+9,k+10,k+1,k))
        stripe=mesh('Shoe_blue_stripe',verts,faces,BLUE,hip)
        active(stripe)
        mod=stripe.modifiers.new('inset_panel_thickness','SOLIDIFY')
        mod.thickness=.002
        bpy.ops.object.modifier_apply(modifier=mod.name)
    box('Shoe_heel_tab', (cx-.105,cy,-.550), (.016,.047,.038), BLUE, .005, hip)
    for i in range(3):
        x = cx+.063+i*.032
        verts, faces = [], []
        # A thin lace ribbon follows the actual upper, without upright tube ends.
        for row in range(13):
            yy = -.061+row*.122/12
            for col in range(3):
                xx = x+(col-1)*.008
                hit, co, normal, _ = upper.ray_cast(Vector((xx,cy+yy,-.30)),Vector((0,0,-1)))
                assert hit
                verts.append(tuple(co+normal*.002))
        for row in range(12):
            for col in range(2):
                k = row*3+col
                faces.append((k,k+1,k+4,k+3))
        lace = mesh('Sneaker_lace', verts, faces, BLUE, hip)
        active(lace)
        mod = lace.modifiers.new('lace_ribbon_thickness','SOLIDIFY')
        mod.thickness = .002
        bpy.ops.object.modifier_apply(modifier=mod.name)
    # Slightly broader sneakers; preserve foot length and Z=0. The larger
    # denim cuff overlaps the unchanged shoe collar instead of exposing it.
    for o in hip.children:
        if o.name.startswith(('Sneaker_', 'Shoe_')):
            bpy.context.view_layer.update()
            local = o.matrix_local.copy()
            inverse = local.inverted()
            for v in o.data.vertices:
                co = local @ v.co
                co.y = cy + (co.y-cy)*1.05
                v.co = inverse @ co
    return hip


leg('LegL', -1)
leg('LegR', 1)

# Walkman on the camera-facing hip, visibly clipped to the belt.
box('Walkman_clip', (.010,-.277,.679), (.053,.047,.043), LEATHER, .006)
box('Orange_walkman', (.010,-.312,.617), (.103,.053,.146), ORANGE, .012)
box('Walkman_window', (.010,-.343,.645), (.043,.009,.037), CREAM, .006)
box('Walkman_button', (.010,-.343,.586), (.048,.008,.016), CREAM, .005)
for i in range(3):
    box('Walkman_top_key', (-.016+i*.023,-.311,.686), (.016,.019,.005), BRASS, .002)

# Arm geometry in the aiming pose; ArmB is subsequently baked back to hanging.
GP = empty('GunPivot', (.035,-.261,1.184), ROOT)
AB = empty('ArmB', (.018,.252,1.188), ROOT)


def cuff(name, pos, direction, parent):
    d = Vector(direction).normalized()
    p = Vector(pos)
    loft(name, [(*(p-d*.035),.074,.075),(*p,.077,.079),(*(p+d*.027),.070,.071)], RIB, parent, seg=28, steps=3)
    tangent = d
    v = Vector((0,1,0))
    v = (v-d*v.dot(d)).normalized()
    u = v.cross(d)


near_sleeve = loft('Near_padded_sleeve', [(0,0,0,.10,.106),(.045,-.050,-.078,.103,.102),
           (.105,-.090,-.120,.097,.096),(.172,-.124,-.132,.088,.088),
           (.235,-.145,-.128,.078,.080)], TEAL, GP, seg=32, steps=6)
near_sleeve = union('Near_padded_sleeve', [near_sleeve,blob('Near_round_shoulder',(0,0,-.02),(.106,.103,.11),TEAL,GP)], TEAL, .005, .08, GP)
cuff('Near_cuff', (.235,-.145,-.120), (.85,-.25,.46), GP)
near_hand = [blob('Near_palm', (.325,.091,-.082), (.065,.053,.068), SKIN, GP)]
# The palm wraps back around the pistol grip; the camera-facing knuckles alone
# would leave a small hidden depth gap between the hand and walnut stock.
# Short wrist bridge keeps the compact cuff seated inside the unchanged hand.
near_hand.append(blob('Near_wrist_bridge', (.278,.104,-.100), (.040,.036,.035), SKIN, GP))
near_hand.append(blob('Palm_grip_contact', (.325,.135,-.085), (.053,.050,.057), SKIN, GP))
# Fuse the grip fingers into the palm to avoid sharp intersection seams.
for i in range(4):
    z = -.035-i*.025
    r = [.023,.024,.022,.019][i]
    near_hand.append(loft('Grip_finger', [(.338,.087,z-.006,r,r),
         (.377,.070,z,r,.023),(.404,.087,z+.004,r*.91,.021),
         (.411,.118,z+.010,r*.75,.018),(.395,.142,z+.012,.010,.013)],
         SKIN, GP, seg=16, steps=3, ref=(0,0,1)))
near_hand.append(loft('Grip_thumb', [(.298,.074,-.045,.028,.025),(.313,.052,-.018,.030,.024),
     (.343,.058,-.003,.027,.023),(.369,.087,-.009,.023,.020),
     (.363,.112,-.024,.013,.015)], SKIN, GP, seg=16, steps=3, ref=(0,0,1)))
union('Near_soft_hand', near_hand, SKIN, .0032, .26, GP)
far_sleeve = loft('Far_padded_sleeve', [(0,.025,0,.097,.102),(.075,.006,-.105,.098,.097),
              (.175,-.010,-.170,.092,.090),(.287,.003,-.160,.084,.082),
              (.392,.015,-.121,.076,.074)], TEAL, AB, seg=32, steps=6)
far_sleeve = union('Far_padded_sleeve', [far_sleeve,blob('Far_round_shoulder',(0,.025,-.02),(.103,.10,.11),TEAL,AB)], TEAL, .005, .042, AB)
cuff('Far_cuff', (.402,.015,-.110), (.77,.1,.5), AB)
far_hand = [blob('Support_palm', (.494,-.322,-.078), (.082,.053,.047), SKIN, AB)]
for i in range(4):
    x = .455+i*.040
    r = [.026,.028,.026,.021][i]
    tip_z = [.003,.019,.009,-.023][i]
    # Staggered knuckles and shorter little finger follow the foreend.
    finger = loft('Support_finger', [
        (x+.009,-.331,-.099,r,.026),
        (x+.004,-.375,-.065,r*1.06,.023),
        (x-.004,-.392,tip_z-.027,r,.022),
        (x-.019,-.378,tip_z,r*.83,.020),
        (x-.025,-.351,tip_z-.014,r*.53,.015)],
        SKIN, AB, seg=20, steps=4, ref=(1,0,0))
    union('Support_finger_sculpt', [finger], SUPPORT_FINGERS[i], .0025, .05, AB)
far_hand.append(loft('Support_thumb', [(.451,-.292,-.079,.032,.029),
    (.439,-.269,-.051,.031,.026),(.450,-.260,-.026,.026,.023),
    (.475,-.273,-.020,.016,.018)], SKIN, AB, seg=16, steps=3))
union('Far_soft_hand', far_hand, SKIN, .003, .20, AB)
# The armed far sleeve follows GunPivot, which the game hides while unarmed.
# ArmB carries the clear stowed sleeve and the invariant supporting grip.
# This keeps both shoulder silhouettes in aim without moving the rifle.
armed_far_sleeve = loft('Armed_far_padded_sleeve', [
    (0,.513,0,.097,.102),(.090,.408,-.095,.098,.097),
    (.205,.250,-.165,.092,.090),(.310,.095,-.153,.084,.082),
    (.419,-.02,-.110,.076,.074)], TEAL, GP, seg=28, steps=5)
armed_far_sleeve = union('Armed_far_padded_sleeve', [armed_far_sleeve,
    blob('Armed_far_round_shoulder',(0,.513,-.02),(.103,.10,.11),TEAL,GP)],
    TEAL,.005,.040,GP)
cuff('Armed_far_cuff',(.419,-.02,-.110),(.77,-.47,.5),GP)

# Shoulder patch is on the outer sleeve, well seated and beveled.
def shoulder_patch(sleeve, side, parent):
    # A curved quad grid ray-projected onto the fused sleeve, then given thickness.
    verts, faces = [], []
    for row in range(5):
        for col in range(7):
            x = -.018+col*.015
            z = -.026-row*.012-x*.24
            origin = Vector((x,side*.3,z))-sleeve.location
            hit, co, normal, _ = sleeve.ray_cast(origin,Vector((0,-side,0)))
            assert hit
            verts.append(tuple(co+sleeve.location+normal*.005))
    for row in range(4):
        for col in range(6):
            a=row*7+col
            faces.append((a,a+1,a+8,a+7) if side<0 else (a+7,a+8,a+1,a))
    o=mesh('Orange_shoulder_patch',verts,faces,ORANGE,parent)
    active(o)
    mod=o.modifiers.new('patch_thickness','SOLIDIFY');mod.thickness=.003;mod.offset=0
    bpy.ops.object.modifier_apply(modifier=mod.name)
    mod=o.modifiers.new('soft_patch_border','BEVEL');mod.width=.0015;mod.segments=2
    bpy.ops.object.modifier_apply(modifier=mod.name)
shoulder_patch(near_sleeve,-1,GP)
shoulder_patch(far_sleeve,1,AB)

# Flintlock, side-by-side hollow barrels. Both bores remain real opaque holes.
gy = .185
loft('Walnut_stock', [(.055,gy+.105,-.045,.073,.041),(.10,gy+.105,-.024,.061,.043),
                  (.17,gy+.105,.008,.045,.044),(.31,gy,-.012,.031,.031),(.46,gy,-.001,.03,.035)], WOOD, GP, seg=28, steps=5, ref=(0,1,0), power=2.7)
box('Stock_buttplate', (.054,gy+.105,-.045), (.014,.086,.139), WOOD_DARK, .007, GP)
box('Wood_pistol_grip', (.301,gy,-.095), (.057,.051,.134), WOOD, .014, GP)
FOREEND_MAT = material('gun_foreend_walnut', '784326')
foreend = box('Walnut_foreend', (.557,gy,-.019), (.291,.116,.086), FOREEND_MAT, .016, GP)
FOREEND_DETAIL_MAT = material('gun_foreend_inset', '62371f')


def barrel(name, x0, x1, y, z, radius, mat):
    seg = 28
    verts, faces = [], []
    # Outside, front annulus, recessed inner wall, dark closing face.
    for x,r in [(x0,radius),(x1,radius),(x1,radius*.70),(x1-.067,radius*.70)]:
        for j in range(seg):
            a = 2*math.pi*j/seg
            verts.append((x,y+r*math.cos(a),z+r*math.sin(a)))
    for k in range(3):
        for j in range(seg):
            faces.append((k*seg+j,k*seg+(j+1)%seg,(k+1)*seg+(j+1)%seg,(k+1)*seg+j))
    faces.append(tuple(reversed(range(seg))))
    faces.append(tuple(3*seg+j for j in range(seg)))
    o = mesh(name, verts, faces, mat, GP)
    o.data.materials.append(BORE)
    for p in o.data.polygons:
        if p.index >= seg*2:
            p.material_index = 1
    return o


for s in (-1,1):
    yy = gy+s*.035
    barrel('Blue_steel_barrel', .355,1.041,yy,.038,.034,STEEL)
    barrel('Brass_muzzle', 1.009,1.050,yy,.038,.038,BRASS)
    for x in (.418,.646,.806):
        barrel('Brass_barrel_band', x-.009,x+.009,yy,.038,.0365,BRASS)
    box('Flint_lockplate', (.322,gy+s*.043,.032), (.131,.019,.059), BRASS, .010, GP)
    hammer = box('Flint_hammer', (.279,gy+s*.048,.093), (.027,.025,.065), BRASS, .005, GP)
    hammer.rotation_euler.y = -.5
    box('Flint_pan', (.374,gy+s*.050,.068), (.047,.030,.016), BRASS, .004, GP)
    for x in (.275,.367):
        blob('Lock_rivet', (x,gy+s*.055,.027), (.006,.004,.006), BRASS, GP, seg=10, rings=6)
box('Barrel_top_rib', (.711,gy,.063), (.659,.013,.012), STEEL, .004, GP)
box('Front_sight', (1.013,gy,.084), (.019,.014,.038), BRASS, .004, GP)
tube('Trigger_guard', [(.23,gy,-.037),(.238,gy,-.103),(.278,gy,-.125),(.347,gy,-.102),(.365,gy,-.036)], .008, STEEL, GP)
tube('Trigger', [(.31,gy,-.034),(.31,gy,-.068),(.291,gy,-.085)], .006, BRASS, GP)

# Seat the stock on the near shoulder; keep muzzle X relative to GunPivot.
# Both grips translate together, so their contact remains invariant in aim.
GRIP_SIDE_OFFSET = -.260
for joint in (GP, AB):
    for o in joint.children:
        if o.type == 'MESH' and not any(part in o.name.lower()
                                      for part in ('sleeve', 'shoulder_patch', 'cuff')):
            o.location.y += GRIP_SIDE_OFFSET
bpy.context.view_layer.update()

# A rigid support limb needs a clear hanging path on the camera side.
# Rebase its shoulder laterally while preserving the successful grip in world space.
old_side = AB.location.y
AB.location.y = -.350
for obj in AB.children:
    if obj.type == 'MESH' and not any(part in obj.name.lower()
            for part in ('sleeve','shoulder_patch','cuff')):
        obj.location.y += old_side - AB.location.y
bpy.context.view_layer.update()

# The reference carries the barrel close to the cheek, above the chest.
# Raise the prop and grip, blending the lift down to zero at each shoulder.
AIM_LIFT = .060
for joint in (GP, AB):
    for o in joint.children:
        if o.type != 'MESH':
            continue
        sleeve = 'sleeve' in o.name.lower() or 'shoulder_patch' in o.name.lower()
        for v in o.data.vertices:
            if sleeve:
                x = (o.matrix_local @ v.co).x
                weight = max(0.0, min(1.0, x / (.265 if joint == GP else .402)))
                v.co.z += AIM_LIFT * weight
            else:
                o.location.z += AIM_LIFT
                break
# Location edits must reach matrix_local before the aiming/rest transform.
# Otherwise the matrix assignment silently discards the support-hand lift.
bpy.context.view_layer.update()

# Transform vertices, not the pivot: base ArmB must have identity rotation.
# A common X/Z axis keeps contact invariant when both pivots follow aim.
# Preserve the horizontal pose and the far shoulder's lateral offset.
old_pivot = AB.location.copy()
AB.location.x = GP.location.x
AB.location.z = GP.location.z
pivot_offset = Matrix.Translation(old_pivot - AB.location)
for o in list(AB.children):
    o.matrix_local = pivot_offset @ o.matrix_local
bpy.context.view_layer.update()
# Godot Z=+PI/2 maps to Blender Y=-PI/2; rest is the inverse bake.
UNPOSE = Matrix.Rotation(math.pi/2, 4, 'Y')
for o in list(AB.children):
    o.matrix_local = UNPOSE @ o.matrix_local

# Head: one fused warm sculpt. Face looks forward with a slight camera-side turn.
HEAD_CENTER = Vector((.097,0,1.391))
YAW = Matrix.Rotation(math.radians(-12),4,'Z')
def hp(p):
    return HEAD_CENTER + YAW.to_3x3() @ Vector(p)


def hb(name, pos, scale, mat=SKIN, seg=24, rings=16):
    o = blob(name, hp(pos), scale, mat, seg=seg, rings=rings)
    o.rotation_euler.z = math.radians(-12)
    return o


head_parts = [hb('Skull', (0,0,0), (.165,.190,.183)),
              hb('Round_jaw', (.038,0,-.050), (.134,.174,.100)),
              hb('Cheek_L', (.052,-.105,-.023), (.059,.071,.072)),
              hb('Cheek_R', (.052,.103,-.023), (.059,.071,.072)),
              hb('Nose', (.181,0,.016), (.033,.027,.028)),
              hb('Ear_L', (-.004,-.192,.004), (.045,.033,.056)),
              hb('Ear_R', (-.004,.192,.004), (.045,.033,.056))]
head = union('Head_peach_sculpt', head_parts, SKIN, .0035, .18)
for v in head.data.vertices:
    local = YAW.to_3x3().inverted() @ (v.co + head.location - HEAD_CENTER)
    for side in (-1,1):
        r2 = ((local.x-.007)/.026)**2 + ((local.z-.007)/.038)**2
        if r2 < 1 and side*local.y > .208:
            local.y -= side*.010*(1-r2)**2
    v.co = YAW.to_3x3() @ local + HEAD_CENTER - head.location
for s in (-1,1):
    hb('Ear_inner', (.007,s*.217,.007), (.021,.004,.029), EAR, seg=16, rings=10)
    # Opaque inset cartoon eyes; glasses have no glass or transparency.
    hb('Eye_white', (.151,s*.079,.075), (.016,.030,.041), EYE)
    hb('Eye_pupil', (.170,s*.078,.075), (.006,.013,.026), PUPIL, seg=16, rings=12)
    hb('Eye_catchlight', (.176,s*.078-.005,.087), (.002,.004,.006), EYE, seg=10, rings=8)
    pts = [hp((.163,s*.079+v,.117+zz)) for v,zz in [(-.027,0),(-.013,.013),(0,.017),(.018,.01)]]
    tube('Eyebrow', pts, .007, HAIR)
    o = ring('Round_black_glasses', (.184,s*.081,.075), .048,.057,.0062, BLACK, parent=None)
    o.data.transform(YAW)
    o.location = HEAD_CENTER
    o.parent = ROOT
    # Ring helper vertices contain positions, so transform them into head space.
    temple = [hp((.184,s*.124,.090)),hp((.104,s*.153,.096)),hp((.014,s*.182,.063)),hp((-.02,s*.186,.028))]
    tube('Glasses_temple', temple, .0055, BLACK)
tube('Glasses_bridge', [hp((.184,-.035,.083)),hp((.198,0,.096)),hp((.184,.035,.083))], .0055, BLACK)
# Project the subtle mouth onto the fused face so it cannot sink into the jaw.
mouth = []
for y,z in [(-.022,-.046),(0,-.049),(.021,-.045)]:
    direction = YAW.to_3x3() @ Vector((-1,0,0))
    hit, co, normal, _ = head.ray_cast(hp((.30,y,z))-head.location, direction)
    assert hit
    mouth.append(tuple(co+head.location+normal*.0013))
tube('Quiet_smile', mouth, .0018, EAR)

# Discrete broad locks sit on a concealed scalp. Keep the creases between
# locks instead of voxel-fusing their silhouettes into a foamy mass.
rng = random.Random(1984)
hb('Hair_cap', (-.039,0,.089), (.155,.177,.144), HAIR)
for latitude, count, rad in [(1.14,6,.062),(.71,9,.066),(.26,10,.064),(-.12,9,.053),(-.60,9,.054),(-.98,7,.050)]:
    for i in range(count):
        a = 2*math.pi*i/count + latitude*.47
        v = Vector((math.cos(latitude)*math.cos(a),math.cos(latitude)*math.sin(a),math.sin(latitude)))
        if (v.x > .35 and latitude < .5) or (latitude < -.2 and v.x > -.20):
            continue
        p = (-.030+v.x*.154,v.y*.176,.073+v.z*.147)
        r = rad*rng.uniform(.92,1.07)
        o = hb('Broad_curl', p, (r*1.08,r*.96,r*1.04), HAIR, seg=16, rings=12)
        o.rotation_euler.x = rng.uniform(-.5,.5)
for p, sc in [((.108,-.105,.171),(.071,.067,.064)),((.129,.005,.167),(.069,.067,.068)),
              ((.086,.112,.180),(.063,.064,.060)),((-.02,0,.247),(.064,.066,.045)),
              ((.041,-.178,.030),(.044,.037,.064))]:
    hb('Forehead_curl',p,sc,HAIR,seg=16,rings=12)

# Uniform final simplification also removes needless bevel/curve tessellation.
# Material delimiters protect the analytic blue toe-cap and hollow muzzle edges.
for o in ROOT.children_recursive:
    if o.type != 'MESH' or len(o.data.polygons) < 50 or o == body or o.name == 'Belt_shell':
        continue
    active(o)
    mod = o.modifiers.new('final_budget', 'DECIMATE')
    if o.name.startswith('Forehead_curl'):
        mod.ratio = .50
    elif o.name.startswith(('Round_black_glasses', 'Glasses_')):
        mod.ratio = .75
    elif 'sleeve' in o.name.lower():
        mod.ratio = .50
    elif o.name.startswith(('Sneaker', 'Jeans', 'Rolled_denim')):
        mod.ratio = .55
    else:
        mod.ratio = .27 if o.active_material == HAIR else .36
    mod.delimit = {'MATERIAL'}
    bpy.ops.object.modifier_apply(modifier=mod.name)
    if 'toe_plane_x' in o or 'hem_plane_z' in o:
        # Collapse decimation may move material-boundary vertices even when
        # MATERIAL is set (that delimiter primarily affects dissolve mode).
        # Restore the analytic plane after simplification, before joining.
        bm=bmesh.new()
        bm.from_mesh(o.data)
        boundary={v for e in bm.edges if len(e.link_faces)==2
                  and e.link_faces[0].material_index != e.link_faces[1].material_index
                  for v in e.verts}
        for v in boundary:
            if 'toe_plane_x' in o:
                v.co.x=o['toe_plane_x']
            else:
                v.co.z=o['hem_plane_z']
        bm.normal_update()
        bm.to_mesh(o.data)
        bm.free()
        o.data.update()

# Cut a real contact cavity into the final support skin at the game angle.
# A slightly expanded duplicate provides clearance and avoids edge-crossing
# triangles that a nearest-vertex projection can leave behind at box corners.
# Simplification can introduce tiny concave bevel facets. Restore a convex hull
# so the cavity cutter and the exported halfspace tests describe the same solid.
bm=bmesh.new()
for vertex in foreend.data.vertices: bm.verts.new(vertex.co)
bmesh.ops.convex_hull(bm,input=list(bm.verts),use_existing_faces=False)
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
# Inlaid dark side panel: a material region on the wood surface, no raised
# shell protruding into the gripping fingers.
for axis, value in ((0,-.1145),(0,.1205),(2,-.0065),(2,.0245)):
    normal=Vector((int(axis==0),0,int(axis==2)))
    co=normal*value
    bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                          dist=.0000001,plane_co=co,plane_no=normal)
bm.normal_update()
for face in bm.faces:
    c=face.calc_center_median()
    face.material_index=int(face.normal.y < -.99 and -.1145<c.x<.1205 and -.0065<c.z<.0245)
bm.to_mesh(foreend.data)
bm.free()
foreend.data.materials.append(FOREEND_DETAIL_MAT)
for face in foreend.data.polygons: face.use_smooth=True
AB.rotation_euler.y = -math.pi/2
bpy.context.view_layer.update()
cutter=foreend.copy()
cutter.data=foreend.data.copy()
bpy.context.collection.objects.link(cutter)
cutter.name='QA_foreend_clearance_cutter'
cutter.scale=Vector((1.0035,1.009,1.012))
bpy.context.view_layer.update()
cutters=[cutter]
# Fingers also clear the real barrel surfaces and their rear bands. Convex
# copies fill the bores only in the temporary tool, preserving the exported gun.
for source in list(GP.children):
    if not source.name.startswith(('Blue_steel_barrel','Brass_barrel_band','Barrel_top_rib')):
        continue
    tool=source.copy();tool.data=source.data.copy()
    bpy.context.collection.objects.link(tool)
    tool.name='QA_metal_clearance_cutter'
    center=sum((v.co for v in source.data.vertices),Vector())/len(source.data.vertices)
    bm=bmesh.new()
    for v in source.data.vertices:
        offset=v.co-center
        bm.verts.new(center+Vector((offset.x*1.003,offset.y*1.04,offset.z*1.04)))
    bmesh.ops.convex_hull(bm,input=list(bm.verts),use_existing_faces=False)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(tool.data);bm.free()
    cutters.append(tool)
bpy.context.view_layer.update()
for o in list(AB.children):
    if o.type != 'MESH' or o.active_material not in (SKIN,*SUPPORT_FINGERS):
        continue
    skin_material=o.active_material
    active(o)
    for tool in cutters:
        modifier=o.modifiers.new('support_grip_clearance','BOOLEAN')
        modifier.operation='DIFFERENCE'
        modifier.solver='MANIFOLD'
        modifier.object=tool
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    bm=bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bmesh.ops.dissolve_degenerate(bm,edges=list(bm.edges),dist=.000001)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    assert all(len(e.link_faces)==2 for e in bm.edges), (o.name, [(len(e.link_faces),e.calc_length()) for e in bm.edges if len(e.link_faces)!=2][:10])
    bm.to_mesh(o.data)
    bm.free()
    o.data.update()
    # Boolean cavity faces are skin, never wood.
    for face in o.data.polygons: face.material_index=0
    o.data.materials.clear()
    o.data.materials.append(skin_material)
for tool in cutters:
    bpy.data.objects.remove(tool,do_unlink=True)
AB.rotation_euler.y = 0
bpy.context.view_layer.update()

# Trim hidden arm interiors separately, before joining overlapping shells.
bpy.context.view_layer.update()
bm=bmesh.new()
for source in ROOT.children_recursive:
    if source.type != 'MESH' or source.parent in (AB,GP): continue
    for vertex in source.data.vertices:
        bm.verts.new(source.matrix_world @ vertex.co)
bmesh.ops.convex_hull(bm,input=list(bm.verts),use_existing_faces=False)
bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.normal_update()
for v in bm.verts: v.co += v.normal * .003
body_mesh=bpy.data.meshes.new('QA_body_clearance')
bm.to_mesh(body_mesh);bm.free()
body_tool=bpy.data.objects.new('QA_body_clearance',body_mesh)
bpy.context.collection.objects.link(body_tool)
body_tool.data.materials.append(TEAL)
seam=blob('QA_shoulder_seam',AB.location,(.140,.140,.140),TEAL,parent=None)
active(body_tool)
mod=body_tool.modifiers.new('exclude_seam','BOOLEAN');mod.operation='DIFFERENCE'
mod.solver='EXACT';mod.object=seam
bpy.ops.object.modifier_apply(modifier=mod.name)
bpy.data.objects.remove(seam,do_unlink=True)
for angle in (0,math.pi/2-.6,math.pi/2,math.pi/2+.6):
    AB.rotation_euler.y=-angle
    bpy.context.view_layer.update()
    for part_index, arm_part in enumerate(list(AB.children)):
        if arm_part.type != 'MESH': continue
        # Separate coincident cutter edges between closed skin shells by a
        # few microns; this survives export welding without visible movement.
        body_tool.location.x = part_index*.000004
        bpy.context.view_layer.update()
        body_tool.data.materials[0]=arm_part.active_material
        active(arm_part)
        mod=arm_part.modifiers.new('hidden_body_clearance','BOOLEAN')
        mod.operation='DIFFERENCE';mod.solver='EXACT';mod.object=body_tool
        bpy.ops.object.modifier_apply(modifier=mod.name)
    print('KAJA_CLEARANCE_POSE',angle,flush=True)
AB.rotation_euler.y=0
bpy.data.objects.remove(body_tool,do_unlink=True)
bpy.context.view_layer.update()
# Clean each closed shell before GLB extraction.
for obj in list(AB.children)+list(GP.children):
    if obj.type != 'MESH': continue
    bm=bmesh.new();bm.from_mesh(obj.data)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000001)
    bmesh.ops.dissolve_degenerate(bm,edges=list(bm.edges),
                                 dist=.0002 if obj.active_material == TEAL else .000001)
    boundary=[e for e in bm.edges if e.is_boundary]
    if boundary: bmesh.ops.holes_fill(bm,edges=boundary,sides=0)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(obj.data);bm.free();obj.data.update()
    obj.data.validate(verbose=True,clean_customdata=False)

# Keep five mesh objects (one static body plus one per animated joint).
# Material surfaces retain face/cloth boundaries, while tiny details no longer
# cause hundreds of independent Godot MeshInstance3D nodes and outline passes.
for parent, name in [(ROOT,'Static_body_head_details'),(GP,'Near_arm_and_flintlock'),
                     (AB,'Far_support_arm'),(bpy.data.objects['LegL'],'Left_jeans_and_sneaker'),
                     (bpy.data.objects['LegR'],'Right_jeans_and_sneaker')]:
    objects = [o for o in parent.children if o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    bpy.context.object.name = name

# Mirror the final simplified left leg, including shoes, cuffs and seams.
# Copy after decimation to prevent solver ordering from creating asymmetry.
bpy.context.view_layer.update()
left = bpy.data.objects['Left_jeans_and_sneaker']
right = bpy.data.objects['Right_jeans_and_sneaker']
right.data = left.data.copy()
reflection = Matrix.Diagonal((1, -1, 1, 1))
right.data.transform(right.matrix_world.inverted() @ reflection @ left.matrix_world)
bm = bmesh.new(); bm.from_mesh(right.data)
bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
bm.to_mesh(right.data); bm.free(); right.data.update()

# Freeze the accepted face/collar/jacket surfaces from the r09 export. Blender's
# decimator can select different diagonals when other objects change; importing
# these immutable material surfaces keeps their positions exactly reproducible.
reference_glb = BASE/'docs/codex_kaja/round09/hero_codex_r09.glb'
existing = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=str(reference_glb))
imported = set(bpy.data.objects)-existing
reference_body = next(o for o in imported if o.name.startswith('Static_body_head_details'))
current_body = bpy.data.objects['Static_body_head_details']
keep_names = {SKIN.name, EAR.name, TEAL.name, RIB.name, BLACK.name,
              EYE.name, PUPIL.name, HAIR.name, SEAM.name}
slots = list(current_body.data.materials)
verts, faces, face_materials = [], [], []
for source, use_reference in ((current_body, False), (reference_body, True)):
    transform = current_body.matrix_world.inverted() @ source.matrix_world
    remap = {}
    for face in source.data.polygons:
        material_name = source.data.materials[face.material_index].name.split('.')[0]
        if (material_name in keep_names) != use_reference:
            continue
        material_index = next(i for i,m in enumerate(slots) if m.name == material_name)
        indices = []
        for i in face.vertices:
            if i not in remap:
                remap[i] = len(verts)
                verts.append(tuple(transform @ source.data.vertices[i].co))
            indices.append(remap[i])
        faces.append(indices);face_materials.append(material_index)
frozen = bpy.data.meshes.new('Accepted_r09_body_surfaces')
frozen.from_pydata(verts, [], faces);frozen.update()
for m in slots: frozen.materials.append(m)
for face, material_index in zip(frozen.polygons, face_materials):
    face.material_index = material_index;face.use_smooth = True
current_body.data = frozen
for obj in imported: bpy.data.objects.remove(obj, do_unlink=True)

# Export only the character, before moving ArmB into the demonstration pose.
OUT.parent.mkdir(parents=True, exist_ok=True)
PREVIEW.mkdir(parents=True, exist_ok=True)
bpy.ops.object.select_all(action='DESELECT')
ROOT.select_set(True)
for o in ROOT.children_recursive:
    o.select_set(True)
bpy.context.view_layer.objects.active = ROOT
triangles = sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in ROOT.children_recursive if o.type == 'MESH')
print('KAJA_MESH_BUDGET', sorted([(o.name, sum(len(p.vertices)-2 for p in o.data.polygons)) for o in ROOT.children_recursive if o.type == 'MESH'], key=lambda p:-p[1])[:20], flush=True)
assert triangles <= 40000, f'Too many triangles: {triangles}'
bpy.ops.export_scene.gltf(filepath=str(OUT), export_format='GLB', use_selection=True,
                          export_yup=True, export_apply=True, export_materials='EXPORT')
print(f'KAJA_EXPORT triangles={triangles} path={OUT}')
stats = {'triangles':triangles, 'meshes':sum(o.type=='MESH' for o in ROOT.children_recursive),
         'materials':len({m for o in ROOT.children_recursive if o.type=='MESH' for m in o.data.materials}), 'generator':'tools/codex/make_kaja.py',
         'builder_sha256':hashlib.sha256(Path(__file__).read_bytes()).hexdigest(), 'round':ROUND,
         'pivot_positions_blender':{o.name:list(o.location) for o in (GP,AB,bpy.data.objects['LegL'],bpy.data.objects['LegR'])}}
(PREVIEW/'model_stats.json').write_text(json.dumps(stats,indent=2)+'\n')
if '--export-only' in sys.argv:
    sys.exit(0)

# Studio preview, soft plastic rather than glossy metal. Export has simple BSDF.
AB.rotation_euler.y = -math.pi/2
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 24
scene.cycles.use_denoising = True
scene.render.resolution_x = 800
scene.render.resolution_y = 800
scene.render.resolution_percentage = 100
scene.world.use_nodes = True
scene.world.node_tree.nodes['Background'].inputs[0].default_value = (.32,.32,.32,1)
scene.world.node_tree.nodes['Background'].inputs[1].default_value = .4
scene.view_settings.view_transform = 'AgX'
floor_mat = material('studio_floor', 'aeb0b4', .75)
box('Studio_floor', (0,0,-.045), (200,200,.08), floor_mat, .005, parent=None)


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


light('Key', (1.2,-3.2,4.5), 450, 4, (1,.94,.86))
light('Fill', (3,2,2.8), 230, 3, (.76,.86,1))
light('Rim', (-2,1,3), 350, 2.5, (1,.70,.4))
camera_data = bpy.data.cameras.new('Preview_camera')
camera = bpy.data.objects.new('Preview_camera',camera_data)
bpy.context.collection.objects.link(camera)
scene.camera = camera
camera_data.type = 'ORTHO'
camera_data.ortho_scale = 2.22
for name, position, target in [
        ('three_quarter', (3,-6,2.7),(.31,0,.83)),
        ('left_side', (0,-6,1.65),(.35,0,.85)),
        ('front', (6,0,2.0),(.20,0,.83)),
        ('back', (-6,0,1.65),(.10,0,.83)),
        ('waist_detail', (2,-6,1.6),(-.025,0,.695)),
        ('shoes_detail', (0,-6,1.20),(-.005,-.03,.16))]:
    camera_data.ortho_scale = .85 if name == 'shoes_detail' else (.65 if name == 'waist_detail' else 2.22)
    camera.location = position
    aim(camera,target)
    scene.render.filepath = str(PREVIEW/f'{name}.png')
    bpy.ops.render.render(write_still=True)
# Detail of the face helps inspect glasses, hair and contact of accessories.
camera_data.ortho_scale = .83
camera.location = (3,-6,2.4)
aim(camera,(.17,-.015,1.40))
scene.render.filepath = str(PREVIEW/'face_detail.png')
bpy.ops.render.render(write_still=True)
camera_data.ortho_scale = .68
camera.location = (2,-6,2.2)
aim(camera,(.48,-.085,1.11))
scene.render.filepath = str(PREVIEW/'hands_detail.png')
bpy.ops.render.render(write_still=True)
print('KAJA_PREVIEWS_COMPLETE')
