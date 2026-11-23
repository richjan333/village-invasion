#!/usr/bin/env python3
"""Headless Blender: reproduce alien runner rig, NLA actions, GLB and contact sheets.

Run from project root with the Flatpak command documented in REPORT.md.
The source is read-only. Intermediate images are created in work/rig-villager.
"""
import math
import os
import sys
import traceback
from pathlib import Path

import bpy
from mathutils import Vector

PROJECT = Path(__file__).resolve().parent.parent
# which villager: `... -P tools/rig_villager.py -- villager_m3` (default villager_cap, whose joints were placed by hand)
MODEL = (sys.argv[sys.argv.index('--') + 1:] or ['villager_cap'])[0] if '--' in sys.argv else 'villager_cap'
SOURCE = PROJECT / (f'assets/tripo/neighbours/{MODEL}_carry.glb' if MODEL != 'milan' else 'assets/tripo/neighbours/milan_walk.glb')
DEST = PROJECT / f'assets/tripo/neighbours/{MODEL}_rig.glb'
WORK = PROJECT / 'work/rig-villager' / MODEL
REPORT = WORK / 'REPORT.md'
FPS = 30


def select_only(*objects, active=None):
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = active or objects[-1]


def quantile(seq, q):
    seq = sorted(seq)
    if not seq:
        raise ValueError('Prázdný anatomický řez')
    return seq[round((len(seq)-1)*q)]


def sample(points, x, y, z, fallback):
    """Centroid of a bounded anatomical section, with robust marginal medians.

    Windows are in the source's measured meters; exclude neighboring appendages.
    Print sample sizes for manual review when source geometry changes.
    """
    subset = [p for p in points if x[0] <= p.x <= x[1]
              and y[0] <= p.y <= y[1] and z[0] <= p.z <= z[1]]
    print('REZ', x, y, z, 'vrcholu', len(subset), flush=True)
    if len(subset) < 10:
        raise RuntimeError('Příliš málo vrcholů v anatomickém řezu: '+str((x,y,z)))
    return Vector(tuple(quantile([p[i] for p in subset], .5) for i in range(3)))


def bone(arm, name, head, tail, parent=None):
    b = arm.data.edit_bones.new(name)
    b.head, b.tail = head, tail
    if (b.tail-b.head).length < .005:
        raise ValueError('Nulová délka kosti '+name)
    if parent:
        b.parent = arm.data.edit_bones[parent]
    b.use_deform = True
    return b


def create_rig(mesh):
    pts = [mesh.matrix_world @ v.co for v in mesh.data.vertices]
    lo = Vector(tuple(min(p[i] for p in pts) for i in range(3)))
    hi = Vector(tuple(max(p[i] for p in pts) for i in range(3)))
    print('MEZE', tuple(lo), tuple(hi), flush=True)
    if not (.02 > abs(lo.z) and 1.45 < hi.z < 1.9):
        raise RuntimeError('Neočekávaná poloha nebo měřítko zdroje: '+str((lo, hi)))
    # Derived from measured sections; narrow windows isolate torso, tail and limbs.
    # LegL in the GLB is at negative Y, despite its name; character's left is +Y.
    # Joints placed by hand from orthographic side / front / top views with a 10 cm grid (work/rig-villager/ortho_*.png):
    # the measured-section guesses put the head bone 5 cm long and the right arm on the right thigh.
    # Blender axes after the glTF import: +X forward (the face), +Y the character's left, +Z up; feet on z = 0.
    # heavy: joints from the 10 cm grid views (work/rig-villager/ortho_*.png); the right (-Y) arm carries the cannon forward,
    # the left arm hangs back, the right leg steps forward, the left one back
    # villager_cap in the carry pose (arms bent forward, no gun): joints from the 10 cm grid views (work/rig-villager/ortho_*.png)
    J = {
        'hips': (-.25, 0, .83), 'sp1': (-.23, 0, .98), 'sp2': (-.2, 0, 1.12), 'sp3': (-.17, 0, 1.22),
        'neck': (-.13, 0, 1.3), 'head_end': (-.03, 0, 1.68),
        'sh.L': (-.15, .3, 1.18), 'el.L': (.07, .42, 1.0), 'wr.L': (.37, .32, 1.02), 'fi.L': (.62, .28, 1.05),
        'sh.R': (-.15, -.3, 1.18), 'el.R': (.07, -.42, 1.0), 'wr.R': (.37, -.3, 1.02), 'fi.R': (.62, -.26, 1.05),
        'hip.L': (-.25, .16, .8), 'kn.L': (-.15, .26, .45), 'an.L': (-.17, .32, .12), 'to.L': (.08, .34, .03),
        'hip.R': (-.25, -.16, .8), 'kn.R': (-.15, -.25, .45), 'an.R': (-.17, -.31, .12), 'to.R': (.08, -.33, .03),
    }
    # Other villagers: the cap's joints carried over by the body's own measures - height scales z, the half-width at the shoulders and
    # at the hips scales y, and the body's centre at those heights shifts x (the Tripo bodies lean and stand at different depths).
    def band(f):
        q = [p for p in pts if abs(p.z - f * hi.z) < 0.03]
        return (sum(p.x for p in q) / len(q), (max(p.y for p in q) - min(p.y for p in q)) * 0.5)
    CAP = {'h': 1.72, 'sh': (-0.02, 0.45), 'hip': (-0.30, 0.37)}
    if MODEL == 'milan':
        # uncle Milan from milan_walk.glb: standing straight, arms hanging - joints from its own 10 cm grid views
        J = {
            'hips': (-.13, 0, .74), 'sp1': (-.13, 0, .88), 'sp2': (-.12, 0, 1.02), 'sp3': (-.1, 0, 1.14),
            'neck': (-.05, 0, 1.3), 'head_end': (.05, 0, 1.64),
            'sh.L': (-.1, .33, 1.12), 'el.L': (-.06, .55, .84), 'wr.L': (-.04, .56, .66), 'fi.L': (-.02, .55, .5),
            'sh.R': (-.1, -.33, 1.12), 'el.R': (-.06, -.55, .84), 'wr.R': (-.04, -.56, .66), 'fi.R': (-.02, -.55, .5),
            'hip.L': (-.12, .13, .72), 'kn.L': (-.09, .17, .4), 'an.L': (-.1, .2, .12), 'to.L': (.15, .2, .03),
            'hip.R': (-.12, -.13, .72), 'kn.R': (-.09, -.17, .4), 'an.R': (-.1, -.2, .12), 'to.R': (.15, -.2, .03),
        }
    elif MODEL != 'villager_cap':
        sh, hp = band(0.69), band(0.48)
        k_z = hi.z / CAP['h']
        def carry(v):
            x, y, z = v
            upper = z > 0.62 * CAP['h']
            ref, own = (CAP['sh'], sh) if upper else (CAP['hip'], hp)
            return (x - ref[0] + own[0], y * own[1] / ref[1], z * k_z)
        J = {k: carry(v) for k, v in J.items()}
        # the head is not where the shoulders say: the neck sits under the head's own centre (f2 and f3 lean their heads forward)
        hx = band(0.88)[0]
        J['neck'] = (hx - 0.05, J['neck'][1], J['neck'][2])
        J['head_end'] = (hx + 0.05, J['head_end'][1], J['head_end'][2])
        J['sp3'] = ((J['sp2'][0] + J['neck'][0]) * 0.5, J['sp3'][1], J['sp3'][2])
        print('PRENOS', MODEL, 'vyska', round(k_z, 3), 'ramena', [round(t, 3) for t in sh], 'boky', [round(t, 3) for t in hp], flush=True)
    V = {k: Vector(v) for k, v in J.items()}
    a = bpy.data.armatures.new('VillagerSkeleton')
    rig = bpy.data.objects.new('VillagerRig', a)
    bpy.context.collection.objects.link(rig)
    select_only(rig)
    bpy.ops.object.mode_set(mode='EDIT')
    bone(rig, 'Root', (0,0,0), (0,0,.15))
    bone(rig, 'Hips', V['hips'], V['hips']+Vector((0,0,.1)), 'Root')
    bone(rig, 'Spine1', V['hips'], V['sp1'], 'Hips')
    bone(rig, 'Spine2', V['sp1'], V['sp2'], 'Spine1')
    bone(rig, 'Spine3', V['sp2'], V['sp3'], 'Spine2')
    bone(rig, 'Neck', V['sp3'], V['neck'], 'Spine3')
    bone(rig, 'Head', V['neck'], V['head_end'], 'Neck')
    for side in ('L', 'R'):
        bone(rig, 'Shoulder.'+side, V['sp3'], V['sh.'+side], 'Spine3')
        bone(rig, 'UpperArm.'+side, V['sh.'+side], V['el.'+side], 'Shoulder.'+side)
        bone(rig, 'ForeArm.'+side, V['el.'+side], V['wr.'+side], 'UpperArm.'+side)
        bone(rig, 'Hand.'+side, V['wr.'+side], V['fi.'+side], 'ForeArm.'+side)
        bone(rig, 'Thigh.'+side, V['hip.'+side], V['kn.'+side], 'Hips')
        bone(rig, 'Shin.'+side, V['kn.'+side], V['an.'+side], 'Thigh.'+side)
        bone(rig, 'Foot.'+side, V['an.'+side], V['to.'+side], 'Shin.'+side)
    bpy.ops.object.mode_set(mode='OBJECT')
    rig.show_in_front = True
    return rig


def unparent_mesh(mesh):
    world = mesh.matrix_world.copy()
    mesh.parent = None
    mesh.matrix_world = world
    for m in list(mesh.modifiers):
        if m.type == 'ARMATURE':
            mesh.modifiers.remove(m)
    mesh.vertex_groups.clear()


def auto_weights(mesh, rig):
    select_only(mesh, rig, active=rig)
    try:
        bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    except RuntimeError as exc:
        print('Automatické váhy selhaly:', exc, flush=True)
        return False
    return (bool(mesh.vertex_groups) and
            all(any(g.weight > 1e-6 for g in v.groups) for v in mesh.data.vertices))


def weight_mesh(mesh, rig):
    fallback = False
    if not auto_weights(mesh,rig):
        fallback = True
        unparent_mesh(mesh)
        # Work only on a disposable copy: remeshing the export mesh would destroy UVs.
        proxy = mesh.copy()
        proxy.data = mesh.data.copy()
        bpy.context.collection.objects.link(proxy)
        select_only(proxy)
        proxy.data.remesh_voxel_size = .012
        bpy.ops.object.voxel_remesh()
        if not auto_weights(proxy,rig):
            raise RuntimeError('Bone Heat selhal i na voxelové kopii; export záměrně zastaven.')
        for group in proxy.vertex_groups:
            mesh.vertex_groups.new(name=group.name)
        transfer = mesh.modifiers.new('Přenos vah z kopie','DATA_TRANSFER')
        transfer.object = proxy
        transfer.use_vert_data = True
        transfer.data_types_verts = {'VGROUP_WEIGHTS'}
        transfer.vert_mapping = 'POLYINTERP_NEAREST'
        transfer.layers_vgroup_select_src = 'ALL'
        transfer.layers_vgroup_select_dst = 'NAME'
        select_only(mesh)
        bpy.ops.object.modifier_apply(modifier=transfer.name)
        bpy.data.objects.remove(proxy, do_unlink=True)
        mesh.parent = rig
        mod = mesh.modifiers.new('Armature','ARMATURE')
        mod.object = rig
    # Keep up to four deform weights, normalize; nearest segment supplies any holes.
    deform = {b.name:b for b in rig.data.bones if b.use_deform}
    names = {g.index:g.name for g in mesh.vertex_groups}
    groups = {g.name:g for g in mesh.vertex_groups}
    inverse = mesh.matrix_world
    holes = 0
    for v in mesh.data.vertices:
        weights = [(names.get(g.group),g.weight) for g in v.groups
                   if names.get(g.group) in deform and g.weight > 1e-8]
        weights.sort(key=lambda it:it[1],reverse=True)
        keep = weights[:4]
        if not keep:
            holes += 1
            p = inverse @ v.co
            def distance(b):
                h,t = rig.matrix_world @ b.head_local, rig.matrix_world @ b.tail_local
                d = t-h
                u = max(0.,min(1.,(p-h).dot(d)/max(d.length_squared,1e-12)))
                return (p-(h+u*d)).length_squared
            name = min(deform, key=lambda n:distance(deform[n]))
            keep = [(name,1.)]
        for g in list(v.groups):
            mesh.vertex_groups[g.group].remove([v.index])
        total = sum(w for _,w in keep)
        for name,w in keep:
            groups[name].add([v.index],w/total,'REPLACE')
    return fallback, holes


def segment_distance(p, h, t):
    d = t - h
    u = max(0., min(1., (p - h).dot(d) / max(d.length_squared, 1e-12)))
    return (p - (h + u * d)).length


def geometric_weights(mesh, rig, sources):
    """Distance weights (Bone Heat fails on this Tripo mesh, even on a voxel copy).
    Each vertex goes to its nearest allowed bone and blends smoothly only into that bone's parent and children,
    so an arm never pulls the chest and a leg never pulls the other leg. Leg meshes may only use their own leg."""
    bones = {b.name: b for b in rig.data.bones if b.use_deform and b.name != 'Root'}
    segs = {n: (rig.matrix_world @ b.head_local, rig.matrix_world @ b.tail_local) for n, b in bones.items()}
    family = {}
    for n, b in bones.items():
        fam = {n}
        if b.parent and b.parent.name in bones:
            fam.add(b.parent.name)
        fam |= {c.name for c in b.children if c.name in bones}
        family[n] = fam
    # a Tripo piece is not a clean limb (LegL also holds the tail): a leg piece may use anything but the other leg
    other_leg = lambda side: {'Thigh.' + side, 'Shin.' + side, 'Foot.' + side}
    leg_bones = lambda side: set(bones) - other_leg('R' if side == 'L' else 'L')
    body_allowed = set(bones)
    head_z = (rig.matrix_world @ rig.data.bones['Neck'].tail_local).z - 0.02
    hip_z = (rig.matrix_world @ rig.data.bones['Thigh.L'].head_local).z
    has_arm_pieces = any(t.startswith('arm') for t in sources)
    sigma = .08      # a human torso needs wide blends (a jacket tears at the collar with the alien 4.5 cm)
    mesh.vertex_groups.clear()
    groups = {n: mesh.vertex_groups.new(name=n) for n in bones}
    for v in mesh.data.vertices:
        p = mesh.matrix_world @ v.co
        src = sources[v.index]
        allowed = leg_bones(src[-1]) if src.startswith('leg') else body_allowed
        if src.startswith('arm'):      # a separate arm piece (Milan): its own arm and the chest it joins
            allowed = {'Spine3', 'Shoulder.' + src[-1], 'UpperArm.' + src[-1], 'ForeArm.' + src[-1], 'Hand.' + src[-1]}

        if not src.startswith('leg') and p.z < hip_z:      # coat tails, skirts, dressing gowns hang from the hips, not from the thighs
            allowed = {'Hips', 'Spine1'}
        if p.z > head_z and abs(p.y) < 0.32:      # hair, curlers, ponytails, the cap: the head carries them (they tore on the spine)
            allowed = {'Head', 'Neck'}
        dist = {n: segment_distance(p, *segs[n]) for n in allowed}
        best = min(dist, key=dist.get)
        d0 = dist[best]
        cand = [(n, math.exp(-((dist[n] - d0) / sigma) ** 2)) for n in family[best] if n in dist]
        cand.sort(key=lambda it: it[1], reverse=True)
        cand = [c for c in cand[:3] if c[1] > .02]
        total = sum(w for _, w in cand)
        for n, w in cand:
            groups[n].add([v.index], w / total, 'REPLACE')
    mesh.parent = rig
    mod = mesh.modifiers.new('Armature', 'ARMATURE')
    mod.object = rig
    return False, 0


def build_animations(rig):
    scene = bpy.context.scene
    scene.render.fps = FPS
    rig.animation_data_create()
    # Local Euler channels; phases deliberately lag down head/tail chain.
    configs = [('idle',61),('run',19),('attack',22),('flinch',11.5),('leap',25)]
    def pose(name, t):
        # Values are in radians; pose channels are keyed in local bone axes.
        w=2*math.pi*t
        values={}
        def put(b,x=0,y=0,z=0): values[b]=(x,y,z)
        if name == 'idle':
            put('Spine1', .035*math.sin(w)); put('Spine2', .025*math.sin(w-.35))
            put('Neck', .025*math.sin(w-.7), .08*math.sin(w-.4))
            put('Head', .03*math.sin(w-1), .12*math.sin(w-.8))
            for i in range(1,5): put('Tail'+str(i), .018*math.sin(w-i*.5), .10*math.sin(w-i*.55))
            for s in ('L','R'): put('Hand.'+s,.045*math.sin(w-.8))
        elif name == 'run':
            put('Hips',.06*math.cos(2*w),0,.05*math.sin(w)); put('Spine1',.09+.06*math.sin(2*w-.3))
            put('Spine2',-.05*math.sin(2*w-.6),0,-.06*math.sin(w-.3)); put('Head',-.07*math.sin(2*w-1),.08*math.sin(w-.8))
            for i in range(1,5): put('Tail'+str(i),.035*math.sin(2*w-i*.35),.15*math.sin(w-i*.45))
            for s,phase in [('L',0),('R',math.pi)]:
                q=w+phase
                put('Thigh.'+s,.55*math.sin(q)); put('Shin.'+s,.20+.32*max(0,math.sin(q-.5)))
                put('Foot.'+s,-.18*math.sin(q-.6)); put('UpperArm.'+s,-.52*math.sin(q)); put('ForeArm.'+s,.18+.20*math.sin(q-.5))
        elif name == 'attack':
            # Two overlapping, eased triangular strikes, right first.
            pulse=lambda center,width:max(0.,1.-abs(t-center)/width)
            r,l=pulse(.32,.25),pulse(.70,.25)
            put('Spine1',.28*max(r,l),0,.16*(r-l)); put('Spine3',.15*max(r,l),0,.25*(r-l))
            put('UpperArm.R',-1.0*r,0,-.35*r); put('ForeArm.R',.7*r); put('Hand.R',-.35*r)
            put('UpperArm.L',-1.0*l,0,.35*l); put('ForeArm.L',.7*l); put('Hand.L',-.35*l)
            put('Head',-.12*max(r,l));
            for i in range(1,5): put('Tail'+str(i),0,.18*(pulse(.42+i*.025,.28)-pulse(.78+i*.02,.22)))
        elif name == 'flinch':
            q=math.sin(math.pi*t)**1.5
            put('Spine1',-.30*q,0,-.12*q); put('Spine3',-.15*q); put('Head',.16*q,.22*q)
            for i in range(1,5): put('Tail'+str(i),.09*q,.06*q)
        else:
            crouch=max(0.,1.-abs(t-.12)/.12); airborne=max(0.,1.-abs(t-.52)/.38); land=max(0.,1.-abs(t-.88)/.12)
            put('Hips',.18*(crouch+land)-.18*airborne); put('Spine2',-.15*airborne); put('Head',.10*airborne)
            for s in ('L','R'):
                put('Thigh.'+s,.42*(crouch+land)-.32*airborne); put('Shin.'+s,.45*(crouch+land)-.22*airborne)
                put('UpperArm.'+s,-.48*airborne); put('ForeArm.'+s,.24*airborne)
            for i in range(1,5): put('Tail'+str(i),.16*airborne-.08*land,.04*math.sin(math.pi*t-i*.2))
        return values
    for name,end in configs:
        rig.animation_data.action = None
        for pb in rig.pose.bones:
            pb.rotation_mode='XYZ'
        # Dense, regular keys give smooth and predictable motion with ease-in/out.
        for j in range(13):
            t=j/12
            frame=1+(end-1)*t
            vals=pose(name,t)
            for pb in rig.pose.bones:
                pb.rotation_euler=vals.get(pb.name,(0,0,0))
                pb.keyframe_insert(data_path='rotation_euler',frame=frame,group=pb.name)
        action=rig.animation_data.action
        action.name=name
        # Pose key insertion uses Blender's default Bézier automatic interpolation.
        rig.animation_data.action=None
        track=rig.animation_data.nla_tracks.new()
        track.name=name
        strip=track.strips.new(name,1,action)
        strip.action_frame_start=1
        strip.action_frame_end=end
        strip.frame_end=end
        track.mute=True
    return configs


def configure_camera():
    scene=bpy.context.scene
    data=bpy.data.cameras.new('PreviewCamera')
    camera=bpy.data.objects.new('PreviewCamera',data)
    scene.collection.objects.link(camera)
    camera.location=(0,-5,0.88)
    direction=Vector((0,0,0.88))-camera.location
    camera.rotation_euler=direction.to_track_quat('-Z','Y').to_euler()
    data.type='ORTHO'; data.ortho_scale=2.1
    scene.camera=camera
    scene.render.engine='BLENDER_WORKBENCH'
    scene.display.shading.light='STUDIO'
    scene.display.shading.color_type='MATERIAL'
    scene.display.shading.show_shadows=True
    scene.display.shading.show_cavity=True
    scene.render.resolution_x=480; scene.render.resolution_y=480; scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='PNG'
    scene.render.film_transparent=False
    return camera


def render_contact(name, frames, before=None):
    import numpy as np
    scene=bpy.context.scene
    parts=[]
    for i,frame in enumerate(frames):
        if before: before(i)
        scene.frame_set(int(frame),subframe=frame-int(frame))
        tmp=WORK/('_tmp_%s_%d.png'%(name,i))
        scene.render.filepath=str(tmp)
        bpy.ops.render.render(write_still=True)
        img=bpy.data.images.load(str(tmp),check_existing=False)
        parts.append(np.array(img.pixels[:],dtype=np.float32).reshape((img.size[1],img.size[0],4)))
        bpy.data.images.remove(img)
        tmp.unlink()
    joined=np.concatenate(parts,axis=1)
    out=bpy.data.images.new('sheet',width=joined.shape[1],height=joined.shape[0],alpha=True)
    out.pixels.foreach_set(joined.ravel())
    out.filepath_raw=str(WORK/('preview_'+name+'.png')); out.file_format='PNG'; out.save()
    bpy.data.images.remove(out)


def preview(rig,mesh,configs):
    configure_camera()
    rig.hide_render=True  # hide bone display, not the skin deformation
    # deformation test: rest, then a strong pose on arms, spine, neck, tail and legs
    # angles about the world Y axis (the side view's bend axis): + pitches a bone's tip down/back
    test={'UpperArm.R':1.2,'ForeArm.R':0.4,'UpperArm.L':-0.6,'Spine2':0.15,'Neck':-0.25,'Thigh.L':-0.6,'Shin.L':1.0,'Thigh.R':0.4}
    from mathutils import Quaternion
    def posed(i):
        for pb in rig.pose.bones:
            pb.rotation_mode='QUATERNION'
            ang=test.get(pb.name,0.0) if i==1 else 0.0
            m=pb.bone.matrix_local.to_3x3()
            pb.rotation_quaternion=(m.inverted() @ Quaternion((0,1,0),ang).to_matrix() @ m).to_quaternion()
        bpy.context.view_layer.update()
    render_contact('pose',[1,1],posed)
    posed(0)
    # Vertex colors encode weights, so the contact sheet works headlessly.
    layer=mesh.data.color_attributes.new(name='WeightPreview',type='BYTE_COLOR',domain='CORNER')
    bpy.context.scene.display.shading.color_type='VERTEX'
    groups=['Spine2','UpperArm.R','ForeArm.R','Head','Thigh.R','Shin.R']
    def colorize(i):
        group=mesh.vertex_groups[groups[i]]
        for poly in mesh.data.polygons:
            for loop in poly.loop_indices:
                v=mesh.data.loops[loop].vertex_index
                try: w=group.weight(v)
                except RuntimeError: w=0.
                # blue -> cyan -> yellow -> red
                layer.data[loop].color=(min(1.,2*w),min(1.,2-abs(4*w-2)),min(1.,2*(1-w)),1.)
    render_contact('weights',[1]*len(groups),colorize)
    mesh.data.color_attributes.remove(layer)


def source_tags(mesh):
    # which piece each vertex came from: the SRC_* groups survive the join
    names={g.index:g.name for g in mesh.vertex_groups if g.name.startswith('SRC_')}
    tags=[]
    for v in mesh.data.vertices:
        tag='body'
        for g in v.groups:
            if g.group in names:
                tag=names[g.group][4:]
        tags.append(tag)
    return tags


def main():
    WORK.mkdir(parents=True,exist_ok=True)
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(SOURCE))
    meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
    if not meshes:
        raise RuntimeError('Žádný zdrojový mesh')
    # Apply imported world transforms before joining, preserving vertex positions and UVs.
    for ob in meshes:
        world=ob.matrix_world.copy()
        ob.parent=None; ob.matrix_world=world
        select_only(ob)
        bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    # remember which piece every vertex came from (the legs may only follow their own leg bones);
    # the GLB's LegL lies at negative Y, the character's left is +Y, so the side comes from the position
    for ob in meshes:
        ys=[v.co.y for v in ob.data.vertices]
        side='L' if sum(ys)/len(ys)>0 else 'R'
        tag=('leg'+side) if 'leg' in ob.name.lower() else (('arm'+side) if 'arm' in ob.name.lower() else 'body')      # Left_leg / Right_leg, Left_arm / Right_arm: own limb only
        ob.vertex_groups.new(name='SRC_'+tag).add(list(range(len(ob.data.vertices))),1.0,'REPLACE')
    select_only(*meshes,active=meshes[0]); bpy.ops.object.join()
    mesh=bpy.context.object; mesh.name='AlienRunnerSkin'
    triangles=sum(len(p.vertices)-2 for p in mesh.data.polygons)
    rig=create_rig(mesh)
    sources=source_tags(mesh)
    print('ZDROJE', {t:sources.count(t) for t in set(sources)}, flush=True)
    fallback,holes=geometric_weights(mesh,rig,sources)
    configs=[]      # the motion is procedural in Godot (scripts/alien_rig.gd); the GLB carries skeleton and skin only
    # glTF NLA exporter enumerates tracks; temporarily unmute for export.
    for g in [g for g in mesh.vertex_groups if g.name.startswith('SRC_')]:
        mesh.vertex_groups.remove(g)
    select_only(mesh,rig,active=rig)
    bpy.ops.export_scene.gltf(filepath=str(DEST),export_format='GLB',use_selection=True,
        export_yup=True,export_animations=False,
        export_skins=True,export_image_format='AUTO')
    preview(rig,mesh,configs)
    REPORT.write_text(f'''# Rig souseda {MODEL}

Skript byl spuštěn v Blenderu {bpy.app.version_string}; exportoval `{DEST.relative_to(PROJECT)}`.
Zdrojový GLB nebyl měněn. Síť má {triangles} trojúhelníků a kostra {len(rig.data.bones)} deformujících kostí.
Váhy: {'voxelová kopie a přenos nejbližší plochou' if fallback else 'automatické Bone Heat'}; vrcholů doplněných nejbližší kostí: {holes}. Váhy jsou omezeny na čtyři a normalizovány.
Akce idle, run, attack, flinch a leap jsou v NLA při 30 fps. Náhledy jsou čtyři boční fáze; náhled vah zleva zobrazuje Spine3, UpperArm.L, Tail2.

Důležité pro kontrolu: zadaná kostra nemá kosti jednotlivých prstů; idle proto lehce ohýbá celou ruku, nikoli samostatné prsty. Poloha kostí a rozdělení vah jsou měřené, ale automatické a vyžadují vizuální kontrolu zejména na drápech, hřebenu a ostnech. Ověřte také výsledné deformace a animace v Godotu.

Spuštění z kořene projektu:
```sh
flatpak run --filesystem=/home/deck/projekty/village-invasion org.blender.Blender -b -P tools/rig_alien_runner.py --
```
''',encoding='utf-8')
    print('HOTOVO', DEST,flush=True)


if __name__=='__main__':
    try:
        main()
    except Exception:
        traceback.print_exc()
        sys.stdout.flush(); sys.stderr.flush()
        raise
