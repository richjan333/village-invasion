"""Finish the seven existing villagers, keeping game pivots and gun components.
blender -b --python tools/villagers_polish.py -- <baseline-dir> <output-dir>
Blender coordinates: Z up, +X forward; all helper positions are world space.
"""
import bpy,bmesh,math,os,sys,json,random
from mathutils import Vector,Matrix
from mathutils.bvhtree import BVHTree
sys.path.insert(0,os.path.join(os.getcwd(),'tools'))
import charlib as L
SRC,OUT=map(os.path.abspath,sys.argv[sys.argv.index('--')+1:][:2]);os.makedirs(OUT,exist_ok=True)
NAMES=['villager_cap','villager_m3','villager_old','milan','villager_scarf','villager_f2','villager_f3']
CFG={
 'villager_cap':dict(skin='#edb48e',cloth='#25475d',cuff='#193c4b',accent='#d6ae69',hair='#503328',iris='#6d6242',trou='#344b6a',width=1.0),
 'villager_m3':dict(skin='#e5ac87',cloth='#956b56',cuff='#75503e',accent='#c5ac7d',hair='#37271f',iris='#667b6d',trou='#46546b',width=.93),
 'villager_old':dict(skin='#e5b391',cloth='#8c704e',cuff='#c0b497',accent='#9d9a77',hair='#d6d0c5',iris='#7d8b92',trou='#484b48',width=.99),
 'milan':dict(skin='#e4ac85',cloth='#70513c',cuff='#5a4030',accent='#b6955f',hair='#c9c7be',iris='#697e89',trou='#353e46',width=1.01),
 'villager_scarf':dict(skin='#edbd99',cloth='#956270',cuff='#ddd1b8',accent='#474b6b',hair='#b1ada5',iris='#6c7f6d',trou='#8b6d55',width=.98),
 'villager_f2':dict(skin='#efbb97',cloth='#a77b89',cuff='#e4dac5',accent='#598d89',hair='#654635',iris='#795d47',trou='#8d626f',width=.96),
 'villager_f3':dict(skin='#efba94',cloth='#e6ddcb',cuff='#344d67',accent='#a54b68',hair='#7c4a31',iris='#5f839b',trou='#70859d',width=.94),
}

def mat(name,col,rough=.68,metal=0):return L.mat('village_'+name,col,rough=rough,metal=metal)
def adopt(o,parent):
    M=Matrix.Translation(o.location)@o.rotation_euler.to_matrix().to_4x4()@Matrix.Diagonal((*o.scale,1))
    if parent:M=parent.matrix_world.inverted()@M
    o.data.transform(M);o.location=(0,0,0);o.rotation_euler=(0,0,0);o.scale=(1,1,1);o.parent=parent
    return o
def blob(name,c,size,m,parent,rot=(0,0,0)):return adopt(L.blob(name,c,size,m,24,rot=rot),parent)
def line(name,pts,r,m,parent,rend=None,flat=1):
    return adopt(L.strand(name,pts,r,r if rend is None else rend,m,segs=8,rings=max(12,len(pts)*3) if len(pts)<12 else len(pts),flat=flat),parent)
def box(name,c,size,m,parent,r=.008):return adopt(L.box(name,c,size,m,r,seg=3),parent)
def ring(name,c,r,t,m,parent,normal=(1,0,0)):
    bpy.ops.mesh.primitive_torus_add(major_segments=32,minor_segments=8,major_radius=r,minor_radius=t)
    o=bpy.context.object;o.name=name;o.location=c;o.rotation_euler=Vector(normal).to_track_quat('Z','Y').to_euler();o.data.materials.append(m)
    for p in o.data.polygons:p.use_smooth=True
    return adopt(o,parent)
def bounds(o):
    bpy.context.view_layer.update()
    pts=[o.matrix_world@Vector(c) for c in o.bound_box]
    return Vector(tuple(min(p[i] for p in pts) for i in range(3))),Vector(tuple(max(p[i] for p in pts) for i in range(3)))
def center(o):
    a,b=bounds(o);return (a+b)/2
def tree(o):
    bpy.context.view_layer.update()
    return BVHTree.FromPolygons([o.matrix_world@v.co for v in o.data.vertices],[tuple(p.vertices) for p in o.data.polygons])
def fit(obj,pts,offset=.003):
    bvh=tree(obj);out=[]
    for p in pts:
        h,n,_,_=bvh.find_nearest(Vector(p));out.append(tuple(h+n*offset))
    return out
def delete(o):
    if not o:return
    for ch in list(o.children_recursive):bpy.data.objects.remove(ch,do_unlink=True)
    bpy.data.objects.remove(o,do_unlink=True)
def remove_prefix(*prefixes):
    for o in list(bpy.data.objects):
        if o.type=='MESH' and o.name.startswith(prefixes):delete(o)
def warp(o,fn):
    M=o.matrix_world;inv=M.inverted()
    for v in o.data.vertices:v.co=inv@Vector(fn(M@v.co))
def union(parts,name,parent,m,voxel=.0045,target=6500):
    # Bake to world before union, so a source mesh origin cannot shift the sculpt.
    for o in parts:
        M=o.matrix_world.copy();o.data.transform(M);o.parent=None;o.matrix_world=Matrix.Identity(4)
    bpy.ops.object.select_all(action='DESELECT')
    for o in parts:o.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    if len(parts)>1:bpy.ops.object.join()
    o=bpy.context.object;o.name=name
    mod=o.modifiers.new('Continuous sculpt','REMESH');mod.mode='VOXEL';mod.voxel_size=voxel;bpy.ops.object.modifier_apply(modifier=mod.name)
    mod=o.modifiers.new('Soft sculpt finish','SMOOTH');mod.factor=.6;mod.iterations=4;bpy.ops.object.modifier_apply(modifier=mod.name)
    count=sum(len(p.vertices)-2 for p in o.data.polygons)
    if count>target:
        mod=o.modifiers.new('Game resolution','DECIMATE');mod.ratio=target/count;bpy.ops.object.modifier_apply(modifier=mod.name)
    o.data.materials.clear();o.data.materials.append(m)
    for p in o.data.polygons:p.material_index=0;p.use_smooth=True
    return adopt(o,parent)

def recolor(root):
    for o in root.children_recursive:
        if o.type!='MESH':continue
        for i,m in enumerate(o.data.materials):
            n=m.name
            if n.startswith(('skin_vinyl','skin_peach')):new=skin
            elif n.startswith(('cloth_vinyl','coat_brown_tweed')):new=cloth
            elif n.startswith(('cuff_vinyl','coat_fold_brown')):new=cuff
            elif n.startswith(('hair_vinyl','hair_silver')):new=hair
            elif n.startswith(('trouser','denim_vinyl')):new=trou
            elif n.startswith(('cream_trim','shirt_cream')):new=cream
            elif n.startswith(('piping_','accent_vinyl','housecoat_sash')):new=accent
            elif n.startswith('denim_vest'):new=mat('washed_denim','#4e708b',.79)
            elif n.startswith('shirt_sage'):new=mat('sage_shirt','#a2ac8d',.76)
            elif n.startswith('tracksuit_teal'):new=mat('tracksuit_panel','#386775',.75)
            elif n.startswith('headscarf_navy'):new=mat('scarf_ink','#424b67',.76)
            elif n.startswith('beret_dark_green'):new=mat('beret_felt','#405647',.86)
            elif n.startswith(('sole','bootsole')):new=mat('shoe_sole','#292b2d',.84)
            else:
                if m.use_nodes:
                    bs=m.node_tree.nodes.get('Principled BSDF')
                    if bs and not any(s in n for s in ['brass','gold','barrel','steel','iron','eyes_']):
                        bs.inputs['Roughness'].default_value=max(.58,bs.inputs['Roughness'].default_value)
                continue
            o.data.materials[i]=new

def face(root,name):
    old=bpy.data.objects.get('Head') or bpy.data.objects['Milan_head']
    lo,hi=bounds(old);zc=(lo.z+hi.z)*.5;neckz=lo.z+.018
    eyes=[center(o) for o in bpy.data.objects if o.type=='MESH' and o.name.startswith('Eye_white')]
    mouthc=center(bpy.data.objects['Mouth']);nosec=center(bpy.data.objects['Nose'])
    # Heads and their accessories share a real neck pivot, fixing detached eye/hair motion.
    headpieces=[]
    prefixes=('Head','Milan_head','Cap_','Cream_cap','Ear','Eye_','Brow','Grey_brow','Nose','Mouth','Moustache','Hair','Side_','White_side','Back_white','Green_beret','Beret_','Scarf_','Headscarf','Gray_fringe','Rosy_cheek','Pony','High_','Pink_headband','Swept_','Mullet','Rolled_','Blue_curler','Curler_pin','Upper_','Lip_lower','Smile_teeth','Glasses','Gold_glasses','Pipe_','Big_hoop','Pearl_','Housecoat_earring','Rocker_earring')
    for o in list(root.children_recursive):
        if o.type=='MESH' and o.name.startswith(prefixes):headpieces.append(o)
    # Narrower faces for the younger pair, while retaining individual noses and age.
    hc=Vector(((lo.x+hi.x)*.5,0,zc));sy=cfg['width']
    for o in headpieces:warp(o,lambda p:Vector((p.x,p.y*sy,p.z)))
    for p in eyes:p.y*=sy
    parts=[old]+[o for o in headpieces if o!=old and (o.name=='Nose' or o.name=='Nose_bridge' or (o.name.startswith('Ear') and not o.name.startswith('Ear_inner')))]
    # Blend the separate cheek and nose spheres into one face; keep warm inner ears as shading.
    for o in parts:
        if o.name=='Nose' and name not in ['villager_old','milan']:
            c=center(o);warp(o,lambda p:c+(p-c)*.88)
    remaining_names=[o.name for o in headpieces if o not in parts]
    # Soften the inherited cheek spheres before joining the facial volumes.
    def soften_cheek(p):
        w=math.exp(-((abs(p.y)-.17)/.085)**2-((p.z-(zc-.065))/.075)**2)*max(0,min(1,(p.x-.08)/.10))
        return Vector((p.x-.033*w,p.y*(1-.045*w),p.z))
    warp(old,soften_cheek)
    head=union(parts,'Face',None,skin,target=6800)
    # Blend full cheeks into an uninterrupted jaw silhouette, keeping nose and lips central.
    ry=(hi.y-lo.y)*.5*sy;rz=(hi.z-lo.z)*.5
    def jaw_finish(p):
        q=(p.y/max(.01,ry))**2+((p.z-zc)/max(.01,rz))**2
        front=hc.x+.218*math.sqrt(max(.015,1-q))+.008
        wy=max(0,min(1,(abs(p.y)-.055)/.055))
        wz=max(0,min(1,(zc+.065-p.z)/.075))
        if p.x>front:p.x+=(front-p.x)*wy*wz
        return p
    warp(head,jaw_finish)
    head=union([head],'Face',None,skin,voxel=.004,target=9200)
    bpy.context.view_layer.update()
    anchor=L.empty('Head',(hc.x,0,neckz),root);bpy.context.view_layer.update();adopt(head,anchor)
    for saved_name in remaining_names:
        o=bpy.data.objects.get(saved_name)
        if o is not None and o!=head:
            # Union parts were removed by Blender's join; remaining objects keep their world transforms.
            if o.type=='MESH':
                M=o.matrix_world.copy();o.parent=anchor;o.matrix_parent_inverse=anchor.matrix_world.inverted();o.matrix_world=M
    remove_prefix('Eye_','Brow','Grey_brow','Mouth','Rosy_cheek','Under_eye_fold','Upper_eyelash','Upper_lip','Lip_lower','Smile_teeth','Ear_inner')
    bvh=tree(head)
    white=L.mat('eyewhite_village','#f6eddd',rough=.4)
    iris=L.mat('iris_village',cfg['iris'],rough=.28)
    pupil=L.mat('pupilblack_village','#201d20',rough=.28)
    glint=L.mat('glint_village','#ffffff',rough=.2)
    lid=mat('lid_warm','#c99379',.7);lip=mat('lip_soft','#ae7667',.72)
    for p in eyes:
        h,n,_,_=bvh.ray_cast(Vector((hi.x+.4,p.y,p.z)),Vector((-1,0,0)))
        if h is None:h,n,_,_=bvh.find_nearest(p)
        vy=Vector((0,1,0));vy=(vy-n*n.dot(vy)).normalized();vz=n.cross(vy).normalized()
        R=Matrix(((n.x,vy.x,vz.x),(n.y,vy.y,vz.y),(n.z,vy.z,vz.z))).to_euler()
        blob('Eye_white',h+n*.006,(.013,.030,.036),white,anchor,R)
        blob('Eye_iris',h+n*.019,(.0045,.017,.022),iris,anchor,R)
        blob('Eye_pupil',h+n*.023,(.003,.009,.016),pupil,anchor,R)
        blob('Eye_glint',h+n*.026-vy*.004+vz*.008,(.002,.0035,.004),glint,anchor,R)
        top=[h+vy*t+n*.009+vz*(.032*math.sqrt(max(0,1-(t/.031)**2))) for t in [-.03,-.018,0,.018,.03]]
        line('Upper_eyelid',[tuple(x) for x in top],.003,lid,anchor,rend=.002)
        sg=1 if p.y>0 else -1
        browpts=[(p.x-.01,p.y+sg*t,p.z+.061+(.008 if i==1 else 0)) for i,t in enumerate([-.030,0,.035])]
        line('Expressive_brow',fit(head,browpts,.007),.008 if name in ['villager_old','milan','villager_cap'] else .006,hair,anchor,rend=.004)
    smile=[(mouthc.x,mouthc.y+y,mouthc.z+.006*(abs(y)/.035)**1.7) for y in [-.035,-.020,0,.020,.035]]
    line('Subtle_smile',fit(head,smile,.004),.0037,lip,anchor,rend=.0025)
    # Soft vertex-color blush, rather than raised pink discs on the cheeks.
    m=bpy.data.materials.new('skin_vertex_village');m.use_nodes=True;m.diffuse_color=L.lin(cfg['skin'])
    bs=m.node_tree.nodes['Principled BSDF'];bs.inputs['Roughness'].default_value=.64
    vc=m.node_tree.nodes.new('ShaderNodeVertexColor');vc.layer_name='Color';m.node_tree.links.new(vc.outputs['Color'],bs.inputs['Base Color'])
    head.data.materials.clear();head.data.materials.append(m)
    col=head.data.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='CORNER')
    base=Vector(L.lin(cfg['skin'])[:3]);rose=Vector(L.lin('#dc917e')[:3])
    for loop in head.data.loops:
        p=head.matrix_world@head.data.vertices[loop.vertex_index].co
        w=math.exp(-((abs(p.y)-.145)/.055)**2-((p.z-(sum(e.z for e in eyes)/2-.073))/.048)**2)*max(0,min(1,(p.x-.08)/.12))*.24
        col.data[loop.index].color=(*(base.lerp(rose,w)),1)
    return head,anchor,hc,zc,eyes

def hair_cap(head,anchor,hc,zc,name):
    bvh=tree(head);verts=[];faces=[];N=48;R=15
    for j in range(R+1):
        for i in range(N):
            a=math.tau*i/N
            # Open forehead and ears; the back falls farther onto the nape.
            limit=.95 if math.cos(a)>.35 else 1.62 if math.cos(a)>-.25 else 2.06
            theta=.008+(j/R)*limit
            d=Vector((math.sin(theta)*math.cos(a),math.sin(theta)*math.sin(a),math.cos(theta)))
            c=Vector((hc.x-.035,0,zc+.015));h,n,_,_=bvh.ray_cast(c+d*.65,-d)
            p=h+n*(.018+.020*(1-j/R)) if h is not None else c+Vector((d.x*.22,d.y*.23,d.z*.23))
            verts.append(p)
    for j in range(R):
        for i in range(N):a=j*N+i;b=j*N+(i+1)%N;faces.append((a,b,b+N,a+N))
    me=bpy.data.meshes.new('Haircap');me.from_pydata(verts,[],faces);me.materials.append(hair)
    o=bpy.data.objects.new('Sculpted_hair_cap',me);bpy.context.collection.objects.link(o)
    for p in me.polygons:p.use_smooth=True
    bpy.context.view_layer.objects.active=o;mod=o.modifiers.new('Hair thickness','SOLIDIFY');mod.thickness=.012;bpy.ops.object.modifier_apply(modifier=mod.name)
    return adopt(o,anchor)

def hair_finish(name,head,anchor,hc,zc):
    remove_prefix('Cap_side_hair','Side_grey_hair','White_side_hair','Back_white_hair','Side_lock','Hair_back','Swept_fringe','Swept_crown','Mullet','Gray_fringe','Moustache')
    if name=='villager_m3':remove_prefix('Cap_')
    if name in ['villager_f2','villager_f3']:remove_prefix('Rolled_','Pony_crown')
    if name not in ['villager_old','milan','villager_scarf','villager_cap']:
        cap=hair_cap(head,anchor,hc,zc,name)
        # Broad swept locks; fine grooves follow the same flow.
        for k in range(5):
            y=(k-2)*.068;pts=[(-.08,y,zc+.20),(.04,y*.9,zc+.245),(.17,y*.8,zc+.18),(.19,y*.8,zc+.115)]
            line('Swept_hair_lock',pts,.030,hair,anchor,rend=.012,flat=.75)
            line('Hair_flow_highlight',fit(cap,[pts[0],pts[1],pts[2]],.004),.0025,mat('hair_ridge', '#967054' if name!='villager_m3' else '#584032',.75),anchor)
    for sg in [-1,1]:
        if name in ['villager_cap','villager_old','milan','villager_scarf']:
            # Short layered temples replace stacks of identical hair cylinders.
            for k in range(4):
                z=zc+.11-k*.035
                pts=[(-.055,sg*.215,z+.025),(-.105,sg*.236,z),(-.15,sg*.21,z-.055)]
                line('Brushed_temple',fit(head,pts,.014),.025,hair,anchor,rend=.012,flat=.8)
        elif name=='villager_m3':
            for k in range(4):
                y=sg*(.17+k*.015)
                pts=[(-.08,y,zc+.12),(-.17,y*1.09,zc+.02),(-.20,y,zc-.15),(-.15,y*.95,zc-.22)]
                line('Feathered_mullet',pts,.032,hair,anchor,rend=.009,flat=.7)
        elif name=='villager_f2':
            line('Soft_side_curl',[(-.02,sg*.23,zc+.10),(-.06,sg*.25,zc+.04),(-.03,sg*.25,zc-.01)],.025,hair,anchor,rend=.015)
    if name in ['villager_cap','villager_old','milan']:
        nose=bounds(head)[1].x
        z=zc-.069 if name=='milan' else zc-.067
        for sg in [-1,1]:
            pts=[(nose-.035,sg*.010,z+.013),(nose-.025,sg*.047,z+.004),(nose-.042,sg*.090,z-.024)]
            line('Sculpted_moustache',fit(head,pts,.008),.021 if name=='villager_cap' else .025,hair,anchor,rend=.006,flat=.75)
    if name=='villager_f2':
        remove_prefix('Blue_curler','Curler_pin')
        roller=mat('roller_teal','#77a8ad',.55);inside=mat('roller_inside','#3d686d',.7)
        top=bounds(head)[1].z+.045
        for x,y,z in [(.07,0,top),(-.10,0,top+.005),(.015,-.16,top-.035),(.015,.16,top-.035),(-.12,-.12,top-.045),(-.12,.12,top-.045)]:
            for yy in [-.041,.041]:ring('Curler_rim',(x,y+yy,z),.028,.006,roller,anchor,(0,1,0))
            verts=[];faces=[];ns=24
            for j,(r,yy) in enumerate([(.033,-.04),(.033,.04),(.022,.04),(.022,-.04)]):
                for k in range(ns):a=math.tau*k/ns;verts.append((x+r*math.sin(a),y+yy,z+r*math.cos(a)))
            for j in range(4):
                for k in range(ns):faces.append((j*ns+k,j*ns+(k+1)%ns,((j+1)%4)*ns+(k+1)%ns,((j+1)%4)*ns+k))
            me=bpy.data.meshes.new('Hollow_curler');me.from_pydata(verts,[],faces);me.materials.append(roller)
            o=bpy.data.objects.new('Hollow_hair_roller',me);bpy.context.collection.objects.link(o)
            for p in me.polygons:p.use_smooth=True
            adopt(o,anchor)
    if name=='villager_f3':
        parts=[o for o in bpy.data.objects if o.name.startswith(('High_side_ponytail','High_pony_volume','Ponytail_base','Pony_flow'))]
        if parts:union(parts,'Sculpted_ponytail',anchor,hair,voxel=.005,target=2200)
        remove_prefix('Pink_headband')
        cap=bpy.data.objects['Sculpted_hair_cap']
        pts=[(.025,math.sin(a)*.25,zc+math.cos(a)*.245) for a in [-1.15,-.8,-.4,0,.4,.8,1.15]]
        line('Cloth_headband',fit(cap,pts,.012),.012,accent,anchor,flat=1.5)

def hand(parent,c):
    c=Vector(c);parts=[blob('palm',c,(.041,.034,.047),skin,None),blob('wrist',c+Vector((0,0,.045)),(.029,.027,.035),skin,None)]
    for k in range(4):
        off=(k-1.5)*.014
        parts.append(blob('finger',c+Vector((off,-.003,-.041-abs(k-1.5)*-.004)),(.010,.020,.026),skin,None))
    parts.append(blob('thumb',c+Vector((.034,-.006,-.005)),(.017,.023,.028),skin,None,rot=(0,-.45,0)))
    return union(parts,'Relaxed_hand',parent,skin,voxel=.003,target=850)

def sleeve(parent,sg,shoulder,side,width):
    z=shoulder;y=sg*side
    ctrl=[(-.02,y-sg*.055,z+.060,.022,.025),(-.02,y-sg*.023,z+.025,.067,.070),(-.005,y+sg*.015,z-.055,.084,.081),(.010,y+sg*.035,z-.20,.074,.073),(.035,y+sg*.04,z-.30,.070,.067),(.050,y+sg*.035,z-.43,.060,.058),(.053,y+sg*.033,z-.47,.057,.055)]
    bands=[((k+1)/8,k%2) for k in range(8)] if current=='villager_f3' else None
    o=L.loft('Tailored_sleeve',ctrl,[cloth,cuff] if bands else [cloth],bands=bands,rings=30,segs=20,ref=(1,0,0));adopt(o,parent)
    Lc=(.053,y+sg*.033,z-.474)
    ring('Cuff_edge',Lc,.057,.006,cuff,parent,(0,0,1))
    hand(parent,(.064,y+sg*.032,z-.53))
    # Two soft creases at the elbow and a seam following the back of the sleeve.
    for k in range(2):
        pts=[(.055,y+sg*.015,z-.245-k*.025),(.067,y+sg*.04,z-.255-k*.025),(.052,y+sg*.065,z-.245-k*.025)]
        line('Elbow_fold',fit(o,pts,.002),.004,shade,parent,rend=.002)
    line('Sleeve_seam',fit(o,[(-.075,y,z),(-.065,y+sg*.035,z-.20),(-.01,y+sg*.035,z-.44)],.002),.0025,shade,parent)

def arms(root):
    if current in ['villager_old','milan']:
        for arm_name in ['Left_arm_and_hand','Right_arm_and_hand']:
            ob=bpy.data.objects[arm_name];M=ob.matrix_world;inv=M.inverted()
            skin_ids={i for i,m in enumerate(ob.data.materials) if m==skin}
            skin_vertices={v for p in ob.data.polygons if p.material_index in skin_ids for v in p.vertices}
            if not skin_vertices:continue
            wrist=max((M@ob.data.vertices[i].co).z for i in skin_vertices)
            zcut=wrist+.035
            ci=len(ob.data.materials);ob.data.materials.append(cloth)
            wi=len(ob.data.materials);ob.data.materials.append(cream)
            bm=bmesh.new();bm.from_mesh(ob.data)
            bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),plane_co=inv@Vector((0,0,zcut)),plane_no=M.to_3x3().transposed()@Vector((0,0,1)))
            for f in bm.faces:
                if f.material_index not in skin_ids:f.material_index=wi if (M@f.calc_center_median()).z<zcut else ci
            bm.to_mesh(ob.data);bm.free()
        return
    upper=bpy.data.objects['Support_sleeve_upper'];a,b=bounds(upper);shoulder=b.z-.015;side=(a.y+b.y)/2-.022
    parent=bpy.data.objects['ArmB']
    for o in list(parent.children):
        if o.type=='MESH':delete(o)
    sleeve(parent,1,shoulder,side,1)
    rest=L.empty('RestArm',(0,-side,shoulder),root);bpy.context.view_layer.update();sleeve(rest,-1,shoulder,side,1)

def garment_detail(root):
    if current=='villager_cap':
        torso=bpy.data.objects['Torso'];bm=bmesh.new();bm.from_mesh(torso.data)
        for z in [1.045,1.060]:
            bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),plane_co=(0,0,z),plane_no=(0,0,1))
        torso.data.materials.clear();torso.data.materials.append(cloth);torso.data.materials.append(mat('tracksuit_panel','#386775',.78))
        for f in bm.faces:
            z=f.calc_center_median().z;f.material_index=1 if z>=1.060 else 0
        bm.to_mesh(torso.data);bm.free()
        line('Tracksuit_chest_piping',fit(torso,[(.30,y,1.05) for y in [-.23,-.16,-.08,0,.08,.16,.23]],.005),.004,cream,root)
    if current=='villager_scarf':
        remove_prefix('Apron_bib')
        torso=bpy.data.objects['Torso'];bvh=tree(torso);verts=[];faces=[];ns=16;nr=18
        for j in range(nr+1):
            t=j/nr;z=.66+t*.34;w=.16-.045*t
            for k in range(ns+1):
                u=k/ns*2-1;y=u*w;zz=z-.012*t*t*(1-u*u)
                h,n,_,_=bvh.ray_cast(Vector((.8,y,zz)),Vector((-1,0,0)))
                verts.append(h+n*.009 if h is not None else Vector((.25,y,zz)))
        for j in range(nr):
            for k in range(ns):a=j*(ns+1)+k;faces.append((a,a+1,a+ns+2,a+ns+1))
        me=bpy.data.meshes.new('Tailored_apron_bib');me.from_pydata(verts,[],faces);me.materials.append(cream)
        o=bpy.data.objects.new('Tailored_apron_bib',me);bpy.context.collection.objects.link(o)
        for f in me.polygons:f.use_smooth=True
        adopt(o,root)
        for sg in [-1,1]:line('Apron_bib_topstitch',fit(o,[(.3,sg*.105,.98),(.3,sg*.12,.86),(.3,sg*.15,.68)],.003),.0025,shade,root)
    torso=bpy.data.objects.get('Torso') or bpy.data.objects.get('Shirt_body')
    if torso:
        lo,hi=bounds(torso)
        for sg in [-1,1]:
            pts=[(hi.x*.8,sg*.17,hi.z-.09),(hi.x,sg*.19,(hi.z+lo.z)*.5),(hi.x*.8,sg*.20,lo.z+.055)]
            line('Tailoring_seam',fit(torso,pts,.0025),.0028,shade,root)
    for o in list(root.children_recursive):
        if o.type!='MESH':continue
        if o.name.startswith(('Lower_dress','Lower_apron')):
            lo,hi=bounds(o)
            def fold(p):
                a=math.atan2(p.y,p.x);w=max(0,min(1,(hi.z-p.z)/max(.01,hi.z-lo.z)))
                d=.006*math.sin(a*10+.2)*w;return p+Vector((math.cos(a)*d,math.sin(a)*d,0))
            warp(o,fold)
        if o.name.startswith(('Patch_pocket','Housecoat_patch_pocket','Coat_patch_pocket','Lower_apron_pocket')):
            lo,hi=bounds(o)
            pts=[(hi.x+.002,lo.y+.008,hi.z-.008),(hi.x+.003,(lo.y+hi.y)/2,hi.z-.013),(hi.x+.002,hi.y-.008,hi.z-.008)]
            line('Pocket_stitch',pts,.0022,cream,root)
    if current=='villager_m3':
        vest=bpy.data.objects['Open_denim_vest']
        for sg in [-1,1]:
            pts=[(.19,sg*.11,1.16),(.20,sg*.16,1.02),(.21,sg*.15,.76)]
            line('Denim_topstitch',fit(vest,pts,.003),.003,mat('denim_stitch','#d2b78d',.8),root)
    if current=='milan':
        coat=bpy.data.objects['Open_long_coat'];remove_prefix('Coat_back_seam')
        line('Coat_center_back_seam',fit(coat,[(-.30,0,.51),(-.30,0,.72),(-.28,0,.95),(-.24,0,1.15)],.002),.003,shade,root)
        for o in list(root.children):
            if o.name.startswith('Coat_shoulder_saddle'):
                c=center(o);warp(o,lambda p:c+Vector(((p.x-c.x)*.95,(p.y-c.y)*.85,(p.z-c.z)*.65)))

report={}
for current in NAMES:
    bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=os.path.join(SRC,current+'.glb'))
    root=next(o for o in bpy.data.objects if not o.parent);bpy.context.view_layer.update()
    pivots={o.name:tuple(o.matrix_world.translation) for o in bpy.data.objects if o.type=='EMPTY'}
    cfg=CFG[current]
    skin=mat('skin',cfg['skin'],.65);cloth=mat('cloth',cfg['cloth'],.78);cuff=mat('cuff',cfg['cuff'],.77);accent=mat('accent',cfg['accent'],.72)
    hair=mat('hair',cfg['hair'],.72);trou=mat('trousers',cfg['trou'],.79);cream=mat('cream','#e3d7bd',.8)
    rgb=Vector(L.lin(cfg['cloth'])[:3])*.70
    shade=bpy.data.materials.new('village_stitch_shadow');shade.use_nodes=True;shade.diffuse_color=(*rgb,1);shade.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(*rgb,1);shade.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.8
    recolor(root)
    head,anchor,hc,zc,eyes=face(root,current)
    hair_finish(current,head,anchor,hc,zc)
    arms(root);garment_detail(root)
    for o in list(root.children_recursive):
        if o.type!='MESH' or not o.data.vertices:continue
        bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000001);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free()
        for p in o.data.polygons:
            if len(p.vertices)<=4:p.use_smooth=True
        if o.data.has_custom_normals:o.data.normals_split_custom_set([(0,0,0)]*len(o.data.loops))
        o.data.validate()
    bpy.context.view_layer.update()
    assert all(n in bpy.data.objects for n in pivots),('Missing original pivot',current)
    assert all((Vector(pos)-bpy.data.objects[n].matrix_world.translation).length<.00001 for n,pos in pivots.items()),('Moved original pivot',current)
    # Consolidate details by parent, but retain the named gun and head controls.
    for parent in [o for o in [root]+list(root.children_recursive) if o.type=='EMPTY']:
        parts=[o for o in parent.children if o.type=='MESH' and not o.children and not o.name.startswith(('barrel','stock')) and o.data.vertices and 'vertex' not in ' '.join(m.name for m in o.data.materials)]
        if len(parts)>1:
            bpy.ops.object.select_all(action='DESELECT')
            for o in parts:o.select_set(True)
            bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();bpy.context.object.name=parent.name+'_surfaces'
    total=sum(len(p.vertices)-2 for o in root.children_recursive if o.type=='MESH' for p in o.data.polygons)
    budget=38000
    if total>budget:
        for o in root.children_recursive:
            if o.type=='MESH' and len(o.data.polygons)>600 and len(o.data.materials)==1 and not any('vertex' in m.name for m in o.data.materials):
                bpy.context.view_layer.objects.active=o
                bm=bmesh.new();bm.from_mesh(o.data);bm.verts.ensure_lookup_table()
                protected={v.index for edge in bm.edges if edge.is_boundary or len({f.material_index for f in edge.link_faces})>1 for v in edge.verts}
                allowed=[v.index for v in bm.verts if v.index not in protected];bm.free()
                group=o.vertex_groups.new(name='Interior_reduction');group.add(list(protected),1.0,'REPLACE')
                mod=o.modifiers.new('Crowd mesh budget','DECIMATE');mod.ratio=budget/total;mod.vertex_group=group.name;mod.vertex_group_factor=1000.0
                bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action='DESELECT');root.select_set(True)
    for o in root.children_recursive:o.select_set(True)
    bpy.context.view_layer.objects.active=root
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,current+'.glb'),export_format='GLB',use_selection=True,export_yup=True,export_apply=True,export_cameras=False,export_lights=False)
    count=sum(len(p.vertices)-2 for o in root.children_recursive if o.type=='MESH' for p in o.data.polygons)
    report[current]={'triangles':count,'original_pivots':pivots,'civilian_arm':bool(bpy.data.objects.get('RestArm')),'head_pivot':tuple(anchor.location)}
    print('VILLAGER_FINISH',current,count,'original pivots intact',flush=True)
with open(os.path.join(OUT,'report.json'),'w') as f:json.dump(report,f,indent=2)
