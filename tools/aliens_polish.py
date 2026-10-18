"""Finish the existing five invaders without changing their game pivots.
blender -b --python tools/aliens_polish.py -- <baseline-dir> <output-dir>
Coordinates here are Blender world space: +X forward, Z up.
"""
import bpy,bmesh,os,sys,math,json
from mathutils import Vector,Matrix,Euler
from mathutils.bvhtree import BVHTree
sys.path.insert(0,os.path.join(os.getcwd(),'tools'))
import charlib as L
args=sys.argv[sys.argv.index('--')+1:];SRC,OUT=map(os.path.abspath,args[:2]);os.makedirs(OUT,exist_ok=True)
NAMES=['runner','heavy','drone','rider','burrower']

def material(name,col,rough=.48,metal=.0,em=0):
    return L.mat('invader_'+name,col,rough=rough,metal=metal,em=em)

def adopt(o,parent):
    transform=Matrix.Translation(o.location)@o.rotation_euler.to_matrix().to_4x4()@Matrix.Diagonal((*o.scale,1))
    if parent:transform=parent.matrix_world.inverted()@transform
    o.data.transform(transform);o.location=(0,0,0);o.rotation_euler=(0,0,0);o.scale=(1,1,1);o.parent=parent
    return o

def blob(name,at,size,m,parent,rot=(0,0,0)):
    return adopt(L.blob(name,at,size,m,32,rot=rot),parent)

def box(name,at,size,m,parent,r=.015,rot=(0,0,0)):
    return adopt(L.box(name,at,size,m,r,rot=rot,seg=4),parent)

def line(name,pts,r,m,parent,rend=None):
    return adopt(L.strand(name,pts,r,rend if rend is not None else r,m,segs=8,rings=max(12,len(pts)*3) if len(pts)<12 else len(pts)),parent)

def cyl(name,at,r,length,m,parent,axis='z',r2=None,bevel=.005):
    o=L.cyl(name,at,r,length,m,axis=axis,seg=48,r2=r2)
    if bevel:
        bpy.context.view_layer.objects.active=o
        mod=o.modifiers.new('Soft machined edge','BEVEL');mod.width=bevel;mod.segments=3
        bpy.ops.object.modifier_apply(modifier=mod.name)
        for p in o.data.polygons:p.use_smooth=len(p.vertices)==4
    return adopt(o,parent)

def ring(name,at,r,t,m,parent,normal=(1,0,0)):
    bpy.ops.mesh.primitive_torus_add(major_segments=48,minor_segments=10,major_radius=r,minor_radius=t)
    o=bpy.context.object;o.name=name;o.location=at;o.rotation_euler=Vector(normal).to_track_quat('Z','Y').to_euler();o.data.materials.append(m)
    for p in o.data.polygons:p.use_smooth=True
    return adopt(o,parent)

SHIELD=[(-.68,.92),(.68,.92),(1,.45),(.82,-.55),(0,-1),(-.82,-.55),(-1,.45)]
LEAF=[(-1,.0),(-.62,.78),(.12,1),(.78,.65),(1,.0),(.65,-.65),(-.2,-1),(-.82,-.65)]

def contour(points,count=40):
    out=[];n=len(points)
    for j in range(count):
        q=j/count*n;i=int(q);t=q-i
        a,b,c,d=[Vector(points[k%n]) for k in (i-1,i,i+1,i+2)]
        out.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t))
    return out

def plate(name,c,u,v,w,h,bulge,m,parent,edge=None,shape=SHIELD,surface=None):
    """Closed curved carapace panel with an intentionally drawn silhouette."""
    c,u,v=Vector(c),Vector(u),Vector(v);n=u.cross(v).normalized();outline=contour(shape);verts=[];faces=[];ns=len(outline);nr=7
    tree=world_tree(surface) if surface else None
    def project(p,extra=0):
        if not tree:return p
        hit,norm,_,_=tree.find_nearest(p)
        return hit+norm*(.014+extra)
    for j in range(nr+1):
        t=max(.001,j/nr)
        for q in outline:verts.append(project(c+u*(q.x*w*t)+v*(q.y*h*t)+n*(bulge*(1-t*t)),bulge*(1-t*t)*.08))
    for j in range(nr):
        for i in range(ns):
            a=j*ns+i;b=j*ns+(i+1)%ns;faces.append((a,b,b+ns,a+ns))
    faces.append(tuple(reversed(range(ns))))
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.materials.append(m)
    o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o)
    for p in me.polygons:p.use_smooth=True
    mod=o.modifiers.new('Carapace thickness','SOLIDIFY');mod.thickness=.018
    bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
    adopt(o,parent)
    if edge:
        # A narrow raised edge also keeps panels readable in the game's toon renderer.
        pts=[tuple(project(c+u*(q.x*w*.94)+v*(q.y*h*.94)+n*(bulge*(1-.94**2)+.006),.008)) for q in outline]
        line(name+'_edge',pts+[pts[0]],.006,edge,parent)
    return o

def world_tree(obj):
    return BVHTree.FromPolygons([obj.matrix_world@v.co for v in obj.data.vertices],[tuple(p.vertices) for p in obj.data.polygons])

def fitted(obj,pts,offset=.008):
    tree=world_tree(obj);out=[]
    for p in pts:
        hit,n,_,_=tree.find_nearest(Vector(p));out.append(tuple(hit+n*offset))
    return out

def sculpt_base(o):
    # Preserve material boundaries while relaxing the inherited triangulated surfaces.
    bm=bmesh.new();bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000002)
    for _ in range(2):bmesh.ops.smooth_vert(bm,verts=list(bm.verts),factor=.18,use_axis_x=True,use_axis_y=True,use_axis_z=True)
    for face in bm.faces:face.smooth=True
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free()

def delete(o):
    if not o:return
    for ch in list(o.children_recursive):bpy.data.objects.remove(ch,do_unlink=True)
    bpy.data.objects.remove(o,do_unlink=True)

def remove_material_faces(o,keys):
    bm=bmesh.new();bm.from_mesh(o.data)
    ids={i for i,m in enumerate(o.data.materials) if any(m.name.startswith(k) for k in keys)}
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.material_index in ids],context='FACES')
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS');bm.to_mesh(o.data);bm.free()

def remap(root):
    for o in root.children_recursive:
        if o.type!='MESH':continue
        for i,m in enumerate(o.data.materials):
            n=m.name
            if n.startswith('alien_purple'):o.data.materials[i]=skin
            elif n.startswith('alien_chitin'):o.data.materials[i]=shell
            elif n.startswith('dorsal_highlight'):o.data.materials[i]=red
            elif n.startswith('alien_plate_edge'):o.data.materials[i]=trim
            elif n.startswith('teeth_ivory'):o.data.materials[i]=ivory
            elif n.startswith('mouthdark') or n.startswith('lens_glass'):o.data.materials[i]=black
            elif n.startswith('alien_cyan_emission'):o.data.materials[i]=glow

def runner(root):
    for name in ['Eye_glow_L','Eye_glow_R','Mouth_glow']:delete(bpy.data.objects.get(name))
    # Recess the old luminous mouth, so light belongs to the eye line and glands.
    head=bpy.data.objects['Head']
    for i,m in enumerate(head.data.materials):
        if m==glow:head.data.materials[i]=black
    tail=bpy.data.objects['Tail']
    for vert in tail.data.vertices:
        p=tail.matrix_world@vert.co
        p.x+=.19*max(0,min(1,(p.x+.43)/.15));vert.co=tail.matrix_world.inverted()@p
    # Shoulder/elbow caps become fitted directional shells instead of spheres.
    for name,sg,pivot in [('Left_arm',-1,'ArmL'),('Right_arm',1,'ArmR')]:
        arm=bpy.data.objects[name]
        # Material names have already been normalized.
        remove_material_faces(arm,['invader_shell','invader_ridge'])
        pa=bpy.data.objects[pivot]
        plate('Runner_shoulder_carapace',(0.04,sg*.335,1.245),(-sg,0,0),(0,0,1),.19,.20,.075,shell,pa,trim,LEAF)
        plate('Runner_forearm_guard',(.39,sg*.42,.83),(-sg,0,0),(0,0,1),.20,.095,.045,red,pa,trim,LEAF)
        line('Runner_arm_nerve',[(.17,sg*.39,1.12),(.24,sg*.45,.99),(.38,sg*.46,.91)],.009,glow,pa)
    for sg in [-1,1]:
        line('Runner_recessed_eye',fitted(head,[(.39,sg*.184,1.56),(.51,sg*.174,1.53),(.64,sg*.12,1.49)],.010),.024,black,head)
        line('Runner_luminous_eye',fitted(head,[(.405,sg*.195,1.56),(.51,sg*.189,1.531),(.635,sg*.134,1.495)],.027),.012,glow,head)
        line('Runner_brow',[(.31,sg*.19,1.60),(.45,sg*.205,1.59),(.62,sg*.147,1.54)],.023,shell,head,rend=.012)
        line('Runner_helmet_inlay',fitted(head,[(-.12,sg*.12,1.63),(.08,sg*.185,1.695),(.29,sg*.20,1.65)]),.007,trim,head)
        plate('Runner_cheek',(.36,sg*.167,1.39),(-sg,0,0),(0,0,1),.19,.072,.025,red,head,None,LEAF)
    # Thoracic armor follows the forward lean; layered abdomen reads at game scale.
    for j,(x,z,w) in enumerate([(.22,1.18,.21),(.15,1.035,.18),(.02,.90,.135)]):
        plate('Runner_sternum_'+str(j),(x,0,z),(0,1,0),(0,0,1),w,.105,.065,shell,root,trim)
    for sg in [-1,1]:
        plate('Runner_thigh',(.20,sg*.245,.59),(0,1,0),(0,0,1),.11,.16,.055,shell,bpy.data.objects['LegL' if sg<0 else 'LegR'],trim)
    line('Runner_tail_nerve',fitted(tail,[(-.35,-.061,.73),(-.62,-.072,.52),(-.87,-.047,.56),(-1.02,-.018,.76)],.007),.008,glow,root,rend=.003)

def heavy(root):
    remove_material_faces(bpy.data.objects['Head'],['invader_edge'])
    for n in ['Brow_ridge_L','Brow_ridge_R','Mouth_dark','Mouth_glow','Hand_claws']:
        delete(bpy.data.objects.get(n))
    head=bpy.data.objects['Head']
    for i,m in enumerate(head.data.materials):
        if m==glow:head.data.materials[i]=black
    for sg in [-1,1]:
        pa=bpy.data.objects['ArmL' if sg<0 else 'ArmR']
        arm=bpy.data.objects['Left_arm' if sg<0 else 'Right_arm']
        remove_material_faces(arm,['invader_shell','invader_ridge'])
        plate('Heavy_pauldron',(0,sg*.75,1.87),(-sg,0,0),(0,0,1),.29,.25,.115,shell,pa,trim,LEAF)
        for k in range(3):
            line('Heavy_shoulder_vents',[(-.15+k*.075,sg*.85,1.93),(-.10+k*.075,sg*.86,1.81)],.012,black,pa)
        if sg>0:
            plate('Heavy_forearm',(.18,.79,1.23),(1,0,0),(0,0,1),.18,.27,.09,shell,pa,trim)
            for j in range(3):
                blob('Heavy_knuckle',(.27,.66+j*.075,.93),(.065,.039,.070),shell,pa)
                line('Heavy_hand_talon',[(.31,.66+j*.075,.88),(.38,.66+j*.075,.78),(.40,.66+j*.075,.735)],.028,ivory,pa,rend=.004)
    plate('Heavy_breastplate',(.40,0,1.79),(0,1,0),(0,0,1),.47,.29,.15,shell,root,trim)
    for j in range(3):
        plate('Heavy_abdomen_'+str(j),(.42-j*.03,0,1.47-j*.17),(0,1,0),(0,0,1),.34-j*.03,.11,.06,red,root,trim)
    # Recessed core with protective metal rim, rather than an exposed luminous ball.
    cyl('Heavy_core_housing',(.574,0,1.76),.108,.035,black,root,'x')
    ring('Heavy_core_bezel',(.598,0,1.76),.089,.015,trim,root)
    cyl('Heavy_core_glass',(.605,0,1.76),.067,.009,glow,root,'x',bevel=0)
    for sg in [-1,1]:
        plate('Heavy_helmet_cheek',(.43,sg*.16,2.12),(0,1,0),(0,0,1),.11,.11,.045,shell,head,trim)
        line('Heavy_black_visor',[(.455,sg*.16,2.25),(.513,sg*.10,2.23),(.524,sg*.02,2.205)],.036,black,head)
        line('Heavy_amber_visor',[(.51,sg*.16,2.25),(.57,sg*.10,2.23),(.58,sg*.024,2.21)],.020,glow,head)
    plate('Heavy_jaw_guard',(.48,0,2.075),(0,1,0),(0,0,1),.135,.085,.055,red,head,trim)
    for sg in [-1,1]:
        leg=bpy.data.objects['LegL' if sg<0 else 'LegR']
        plate('Heavy_knee',(.32,sg*.35,.66),(0,1,0),(0,0,1),.19,.19,.065,shell,leg,trim)
        plate('Heavy_shin',(.22,sg*.35,.35),(0,1,0),(0,0,1),.15,.18,.045,red,leg,trim)
    # Cannon keeps the original pivot, reach, and recoil axis.
    cn=bpy.data.objects['Cannon'];delete(bpy.data.objects.get('Cannon_shell'));delete(bpy.data.objects.get('Cannon_muzzle'))
    cyl('Cannon_receiver',(.40,-.67,1.65),.20,.48,shell,cn,'x',bevel=.025)
    cyl('Cannon_barrel',(.72,-.67,1.65),.145,.42,black,cn,'x',bevel=.014)
    for x in [.54,.80,.925]:ring('Cannon_reinforcing_ring',(x,-.67,1.65),.151,.019,trim,cn)
    for k in range(6):
        a=math.tau*k/6;y=-.67+math.cos(a)*.178;z=1.65+math.sin(a)*.178
        box('Cannon_cooling_fin',(.66,y,z),(.16,.025,.025),shell,cn,.012,rot=(a,0,0))
    cyl('Cannon_muzzle_recess',(.961,-.67,1.65),.129,.012,black,cn,'x',bevel=0)
    ring('Cannon_charged_muzzle',(.972,-.67,1.65),.090,.013,glow,cn)
    cyl('Cannon_bore',(.965,-.67,1.65),.060,.012,black,cn,'x',bevel=0)
    line('Cannon_power_conduit',[(.05,-.67,1.71),(.12,-.87,1.75),(.34,-.87,1.70),(.43,-.85,1.65)],.028,black,cn)
    line('Cannon_power_strip',[(.13,-.883,1.75),(.26,-.887,1.73),(.37,-.875,1.69)],.009,glow,cn)

def drone(root):
    for n in ['Eye','Rotor']:
        # Eye has only decorative children; Spin is a separate animation pivot.
        delete(bpy.data.objects.get(n))
    # The original saucer body and tendrils remain the foundation.
    dome=adopt(L.loft('Drone_carapace',[(0,0,.075,.49,.49),(0,0,.12,.46,.46),(0,0,.22,.33,.33),(0,0,.30,.17,.17),(0,0,.328,.025,.025)],[shell],rings=24,segs=40),root)
    ring('Drone_carapace_rim',(0,0,.077),.488,.009,trim,root,(0,0,1))
    for sg in [-1,1]:
        line('Drone_carapace_seam',fitted(dome,[(0,sg*.02,.34),(-.14,sg*.16,.29),(-.28,sg*.25,.20),(-.38,sg*.29,.13)]),.007,trim,root)

    for sg in [-1,1]:
        pass
        for k in range(3):
            line('Drone_gill',[(-.25+k*.09,sg*.435,.04),(-.19+k*.09,sg*.46,-.04)],.013,black,root)
        blob('Drone_side_marker',(.12,sg*.48,.01),(.045,.015,.018),glow,root)
    cyl('Drone_optical_mount',(.43,0,.015),.215,.17,shell,root,'x',bevel=.018)
    ring('Drone_lens_outer',(.525,0,.015),.192,.023,trim,root)
    cyl('Drone_lens_well',(.539,0,.015),.167,.026,black,root,'x',bevel=0)
    ring('Drone_iris_glow',(.557,0,.015),.115,.012,glow,root)
    lens=material('drone_lens','#192c40',.15,.45)
    blob('Drone_convex_lens',(.566,0,.015),(.040,.102,.102),lens,root)
    cyl('Drone_central_pupil',(.606,0,.015),.036,.004,black,root,'x',bevel=0)
    # Iris shutters around the sensor, deliberately visible at play distance.
    for k in range(8):
        a=math.tau*k/8
        box('Drone_iris_shutter',(.562,math.cos(a)*.145,.015+math.sin(a)*.145),(.010,.022,.038),shell,root,.005,rot=(a+.35,0,0))
    spin=bpy.data.objects['Spin']
    z=spin.matrix_world.translation.z
    cyl('Drone_rotor_hub',(0,0,z),.080,.10,trim,spin,bevel=.012)
    # Swept blade planform; true thin aerofoil, three vanes sharing Spin.
    for k in range(3):
        a=k*math.tau/3
        raw=[(.055,-.03),(.20,-.03),(.45,.06),(.49,.12),(.38,.15),(.15,.055)]
        pts=[(x*math.cos(a)-y*math.sin(a),x*math.sin(a)+y*math.cos(a),z+.012) for x,y in raw]
        me=bpy.data.meshes.new('swept_rotor');me.from_pydata(pts,[],[tuple(range(len(pts)))]);me.materials.append(red)
        o=bpy.data.objects.new('Drone_swept_rotor',me);bpy.context.collection.objects.link(o)
        bpy.context.view_layer.objects.active=o
        mod=o.modifiers.new('Blade section','SOLIDIFY');mod.thickness=.018;bpy.ops.object.modifier_apply(modifier=mod.name)
        mod=o.modifiers.new('Blade rounded lip','BEVEL');mod.width=.012;mod.segments=3;bpy.ops.object.modifier_apply(modifier=mod.name);adopt(o,spin)
        line('Drone_rotor_tip',[pts[2],pts[3],pts[4]],.006,trim,spin)
    # Tail-mounted receiver antenna and bottom camera light.
    line('Drone_antenna',[(-.36,0,.15),(-.48,0,.28),(-.49,0,.40)],.013,trim,root,rend=.005)
    blob('Drone_antenna_tip',(-.49,0,.40),(.018,.018,.018),glow,root)

def rider(root):
    wheel=bpy.data.objects['Wheel']
    for o in list(wheel.children):delete(o)
    tire=material('rubber','#19212b',.78)
    cyl('Rider_tire',(0,0,.34),.323,.32,tire,wheel,'y',bevel=.035)
    for sg in [-1,1]:
        ring('Rider_sidewall',(0,sg*.151,.34),.275,.021,black,wheel,(0,1,0))
        cyl('Rider_wheel_rim',(0,sg*.168,.34),.220,.032,trim,wheel,'y',bevel=.010)
        cyl('Rider_hub_recess',(0,sg*.19,.34),.170,.012,black,wheel,'y',bevel=.006)
        ring('Rider_hub_ring',(0,sg*.20,.34),.132,.014,red,wheel,(0,1,0))
        cyl('Rider_hub_cap',(0,sg*.21,.34),.070,.025,trim,wheel,'y')
        for k in range(5):
            a=math.tau*k/5
            cyl('Rider_axle_bolt',(.099*math.sin(a),sg*.212,.34+.099*math.cos(a)),.013,.012,ivory,wheel,'y',bevel=.003)
    for k in range(20):
        a=math.tau*k/20
        box('Rider_tread',(.318*math.sin(a),0,.34+.318*math.cos(a)),(.043,.153,.016),shell,wheel,.009,rot=(0,a,0))
    for n in ['Shield','ShieldRim','Brow','Ridge','Skid1','Skid-1']:delete(bpy.data.objects.get(n))
    for sg in [-1,1]:
        plate('Rider_cowling',(-.02,sg*.19,.65),(-sg,0,0),(0,0,1),.48,.14,.055,shell,root,trim,LEAF)
        line('Rider_cowling_inlay',[(-.36,sg*.246,.67),(-.12,sg*.258,.74),(.15,sg*.24,.72)],.008,glow,root)
        for k in range(3):box('Rider_radiator',(-.22+k*.075,sg*.24,.59),(.019,.018,.045),black,root,.008,rot=(0,-.25,0))
    plate('Rider_front_shield',(.53,0,.48),(0,1,0),(0,0,1),.295,.22,.075,red,root,trim)
    plate('Rider_shield_inset',(.603,0,.49),(0,1,0),(0,0,1),.19,.135,.018,shell,root,None)
    line('Rider_shield_warning',[(.63,-.09,.48),(.639,0,.43),(.63,.09,.48)],.012,glow,root)
    eye=bpy.data.objects['Eye'];eye.data.clear_geometry()
    plate('Rider_eye_housing',(.34,0,.79),(0,1,0),(0,0,1),.18,.07,.04,black,eye,trim)
    for sg in [-1,1]:line('Rider_eye',[(.395,sg*.15,.80),(.409,sg*.07,.775),(.41,sg*.025,.765)],.014,glow,eye)
    for sg in [-1,1]:
        line('Rider_stabilizer',[(-.39,sg*.16,.49),(-.48,sg*.22,.30),(-.40,sg*.25,.08)],.026,trim,root)
        box('Rider_skid_pad',(-.39,sg*.25,.055),(.09,.045,.024),black,root,.015)
    ring('Rider_exhaust_rim',(-.62,0,.58),.052,.010,trim,root,(-1,0,0))

def burrower(root):
    drill=bpy.data.objects['Drill']
    for o in list(drill.children):delete(o)
    steel=material('drill_cutting_edge','#acb8bd',.28,.8)
    cyl('Burrower_drill_core',(0,0,1.11),.296,.50,shell,drill,r2=.018,bevel=.004)
    ring('Burrower_drill_socket',(0,0,.86),.31,.024,trim,root,(0,0,1))
    # Two continuous tapered helical cutting flutes; beveled ribbon cross section.
    for phase in [0,math.pi]:
        verts=[];faces=[];steps=180
        for i in range(steps+1):
            t=i/steps;z=.874+.495*t;a=phase+t*math.tau*1.55;r=.30*(1-t)+.018
            for radius,dz in [(r*.91,-.018),(r+.038*(1-t)+.007,-.005),(r+.038*(1-t)+.007,.011),(r*.91,.018)]:
                verts.append((math.cos(a)*radius,math.sin(a)*radius,z+dz*(1-.6*t)))
        for i in range(steps):
            for j in range(4):faces.append((4*i+j,4*i+(j+1)%4,4*(i+1)+(j+1)%4,4*(i+1)+j))
        faces.extend([(0,3,2,1),tuple(4*steps+j for j in range(4))])
        me=bpy.data.meshes.new('helical_flute');me.from_pydata(verts,[],faces);me.materials.append(steel)
        o=bpy.data.objects.new('Burrower_continuous_flute',me);bpy.context.collection.objects.link(o)
        for p in me.polygons:p.use_smooth=True
        adopt(o,drill)
    for n in ['Ring0','Ring1','Ring2','Eye']:
        if n!='Eye':delete(bpy.data.objects.get(n))
    for j in range(3):
        z=.29+j*.23;r=.45-j*.045
        ring('Burrower_shell_joint',(0,0,z),r,.013,black,root,(0,0,1))
    for sg in [-1,1]:
        plate('Burrower_side_armor',(sg*.37,-.04,.42),(0,sg,0),(0,0,1),.27,.23,.055,shell,root,trim)
        for k in range(3):line('Burrower_lateral_vents',[(sg*.405,-.18+k*.09,.45),(sg*.415,-.15+k*.09,.35)],.012,black,root)
    eye=bpy.data.objects['Eye'];eye.data.clear_geometry()
    plate('Burrower_eye_housing',(0,-.42,.535),(1,0,0),(0,0,1),.235,.09,.035,shell,eye,trim)
    for sg in [-1,1]:line('Burrower_eye',[(sg*.18,-.465,.55),(sg*.09,-.478,.52),(sg*.025,-.48,.51)],.018,glow,eye)
    # Sculpted tool fingers replace the straight primitive claws.
    for o in list(root.children):
        if o.name.startswith(('Claw','Vent')):delete(o)
    for sg in [-1,1]:
        blob('Burrower_claw_joint',(sg*.46,0,.23),(.13,.16,.12),black,root)
        plate('Burrower_claw_gauntlet',(sg*.47,0,.29),(0,-sg,0),(sg,0,0),.17,.18,.06,red,root,trim,LEAF)
        for j in [-1,0,1]:
            line('Burrower_excavator_finger',[(sg*.49,j*.09,.22),(sg*.65,j*.13,.19),(sg*.76,j*.15,.09),(sg*.74,j*.15,.045)],.036,steel,root,rend=.009)

reports={}
for name in NAMES:
    current_name=name
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC,name+'.glb'))
    root=next(o for o in bpy.data.objects if o.parent is None)
    pivots={o.name:tuple(o.matrix_world.translation) for o in bpy.data.objects if o.type=='EMPTY'}
    skin=material('hide','#714550',.63)
    shell=material('shell','#283343',.34,.42)
    red=material('ridge','#965261',.42,.30)
    trim=material('edge','#7d919c',.35,.60)
    black=material('recess','#111c29',.48)
    ivory=material('ivory','#d7c4a5',.46)
    glow=material(name+'_signal',{'runner':'#53e4db','heavy':'#ffbf55','drone':'#ff6454','rider':'#f1ad59','burrower':'#67dbd0'}[name],.26,.05,1.4)
    remap(root)
    for o in list(root.children_recursive):
        if o.type=='MESH' and o.name in ['Body','Head','Left_arm','Right_arm','Left_leg','Right_leg','Tail'] and name in ['runner','heavy']:
            sculpt_base(o)
    globals()[name](root)
    # Weld glTF seam duplicates and rebuild smooth normals; keep caps flat.
    for o in list(root.children_recursive):
        if o.type!='MESH':continue
        if not o.data.vertices:continue
        bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000001)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free()
        if o.data.has_custom_normals:o.data.normals_split_custom_set([(0,0,0)]*len(o.data.loops))
        for p in o.data.polygons:
            if len(p.vertices)<=4:p.use_smooth=True
        o.data.validate()
    bpy.context.view_layer.update()
    assert all(n in bpy.data.objects for n in pivots),('Missing pivots',name)
    assert all((Vector(p)-bpy.data.objects[n].matrix_world.translation).length<.00001 for n,p in pivots.items()),('Moved pivots',name)
    # Consolidate new details by their closest animation pivot for bounded draw calls.
    empties=[o for o in [root]+list(root.children_recursive) if o.type=='EMPTY']
    for parent in empties:
        parts=[o for o in parent.children if o.type=='MESH' and not o.children and o.data.vertices]
        if len(parts)>1:
            bpy.ops.object.select_all(action='DESELECT')
            for o in parts:o.select_set(True)
            bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();bpy.context.object.name=parent.name+'_surfaces'
    budget={'runner':36000,'heavy':42000,'drone':24000,'rider':24000,'burrower':22000}[name]
    total=sum(len(p.vertices)-2 for o in root.children_recursive if o.type=='MESH' for p in o.data.polygons)
    if total>budget:
        for o in root.children_recursive:
            if o.type=='MESH' and len(o.data.polygons)>500:
                bpy.context.view_layer.objects.active=o
                mod=o.modifiers.new('Runtime polygon budget','DECIMATE');mod.ratio=budget/total
                bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action='DESELECT');root.select_set(True)
    for o in root.children_recursive:o.select_set(True)
    bpy.context.view_layer.objects.active=root
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,name+'.glb'),export_format='GLB',use_selection=True,export_yup=True,export_apply=True,export_cameras=False,export_lights=False)
    tri=sum(len(p.vertices)-2 for o in root.children_recursive if o.type=='MESH' for p in o.data.polygons)
    reports[name]={'triangles':tri,'pivots':sorted(pivots),'materials':sorted({m.name for o in root.children_recursive if o.type=='MESH' for m in o.data.materials})}
    print('ALIEN_FINISH',name,tri,'pivots intact',flush=True)
with open(os.path.join(OUT,'report.json'),'w') as f:json.dump(reports,f,indent=2)
