"""Shared village authoring. Separate wrappers select character and reviewed round.

Blender headless only. Existing Kaja and Milan builders never import this file.
"""
import sys, math, json, shutil, hashlib
from pathlib import Path
import bpy
from mathutils import Vector, Matrix
import toylib as toy
BASE=Path(__file__).resolve().parents[2]
SPECS={
 'villager_cap':dict(height=1.72,width=1.09,skin='e2a982',eye='493523',hair='4a3322',
     cloth='2a4fa8',pants='27479b',cuff='1a3a82',shoe='f2f0ea',sole='d6d2c4',accent='2a4fa8',armed=True),
 'villager_m3':dict(height=1.75,width=.97,skin='ecc19c',eye='3b5a7a',hair='3a2418',
     cloth='1a1a1e',pants='8aa0c4',cuff='1a1a1e',shoe='1a1410',sole='171310',accent='bc9252',armed=True),
 'villager_old':dict(height=1.59,width=1.09,skin='e6b690',eye='6b7f90',hair='e6e6ea',
     cloth='7a5a38',pants='5a5448',cuff='614527',shoe='3a2c20',sole='241a10',accent='b8a060',armed=False),
 'villager_scarf':dict(height=1.55,width=1.13,skin='efc3a3',eye='5a4a30',hair='a8a8b0',
     cloth='d98f9a',pants='b99878',cuff='efe6d2',shoe='7a4a2a',sole='d9cdb0',accent='efe6d2',armed=True),
 'villager_f2':dict(height=1.63,width=1.06,skin='f0c4a4',eye='3a6a5a',hair='5a3220',
     cloth='e98ab0',pants='f0c4a4',cuff='f4cfe0',shoe='c25a88',sole='7a2e50',accent='4ab0e0',armed=True),
 'villager_f3':dict(height=1.67,width=.89,skin='f3c8a8',eye='2f7a9a',hair='a05a2a',
     cloth='f4f1ea',pants='9ab4d4',cuff='1f3a7a',shoe='f4f1ea',sole='f06aa0',accent='ff3a8a',armed=True),
}

def build(model):
    rnd=next((a.split('=',1)[1] for a in sys.argv if a.startswith('--round=')),'03' if model=='villager_scarf' else '02')
    assert rnd in ('01','02','03');polish=int(rnd)>=2;s=SPECS[model];w=s['width']
    if polish and model=='villager_cap':w*=1.065
    dest=BASE/'docs/codex_chars'/model/f'round{rnd}';dest.mkdir(parents=True,exist_ok=True)
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    root=toy.empty(model+'Codex');root['forward']='+X';root['style']='Kaja milestone1 / Milan r03 matte vinyl'
    root['armed']=s['armed'];root['round']=rnd
    mats={k:toy.material(k+'_vinyl',s[k],.72 if k not in ('cloth','pants') else .80)
          for k in ('skin','eye','hair','cloth','pants','cuff','shoe','sole','accent')}
    skin,iris,hair,cloth,pants,cuff,shoe,sole,accent=[mats[k] for k in ('skin','eye','hair','cloth','pants','cuff','shoe','sole','accent')]
    white=toy.material('eyes_ivory','f7efe1',.58);black=toy.material('eyes_pupil','202126',.65)
    cream=toy.material('cream_trim','eee2cb',.78);brass=toy.material('aged_brass','bc9252',.67,.20)
    wood=toy.material('shotgun_walnut','75452c',.73);iron=toy.material('shotgun_iron','29282d',.65,.12)
    lip=toy.material('lip_rose','c06a62' if model=='villager_scarf' else 'b8384e',.74)
    def blob(n,p,sc,m):return toy.blob(n,p,sc,m,root)
    def box(n,p,d,m,b=.01):return toy.box(n,p,d,m,b,root)
    def tube(n,p,r,m):return toy.tube(n,p,r,m,root)
    # Simple continuous garment proportions: thick, grounded, large-head toy.
    rx=.218*w;ry=.251*w;sy=.298*w
    controls=[(0,0,.692,rx*.88,ry*.92),(0,0,.735,rx,ry),
              (.002,0,.88,rx*1.04,ry*1.04),(.009,0,1.015,rx,ry),
              (.025,0,1.14,rx*.84,ry*.87),(.029,0,1.215,.104,.127)]
    torso=toy.loft('Torso',controls,cloth,root,seg=48,steps=6,vertical=True)
    blob('Neck',(.035,0,1.225),(.083,.095,.094),skin)
    # Lower half has no static pelvis. Every trouser/skin surface belongs to legs.
    ll=toy.empty('LegL',(0,-.157*w,.69),root);lr=toy.empty('LegR',(0,.157*w,.69),root)
    before=set(bpy.data.objects)
    leg_cuff=pants if model=='villager_m3' or (polish and model in ('villager_old','villager_scarf','villager_f2','villager_f3')) else cuff
    low_ankles=(model=='villager_f2' and polish) or (model=='villager_scarf' and int(rnd)>=3)
    if low_ankles:
        y=-.157*w
        toy.loft('Left_calf',[(0,y,.69,.12,.115),(.008,y,.54,.12,.115),
            (.008,y,.37,.100,.095),(-.025,y,.23,.078,.074),(-.025,y,.10,.065,.067)],
            skin if model=='villager_f2' else pants,root,seg=32,steps=5,vertical=True)
        if model=='villager_f2':toy.blob('Left_bare_heel',(-.025,y,.082),(.085,.078,.051),skin,root)
    else:toy.trouser_leg('Left_trousers',-.157*w,pants,leg_cuff,root)
    if polish and model=='villager_cap':
        for name in ('Left_trousers','Left_trousers_cuff'):
            for v in bpy.data.objects[name].data.vertices:
                v.co.x*=1.10;v.co.y=-.157*w+(v.co.y+.157*w)*1.10
    if model in ('villager_scarf','villager_f2'):
        # Visible stockings / bare calves under skirt and soft low clogs.
        if model=='villager_f2' and polish:
            toy.blob('Left_slipper_toe',(.098,-.157*w,.087),(.106,.103,.065),shoe,root)
        else:
            toy.loft('Left_clog',[(.045,-.157*w,.039,.154,.108),(.045,-.157*w,.08,.150,.102),
                (.033,-.157*w,.119,.121,.087),(-.025,-.157*w,.15,.077,.076)],shoe,root,
                seg=32,steps=4,power=2.8,vertical=True)
        toy.loft('Left_clog_sole',[(.04,-.157*w,0,.156,.107),(.04,-.157*w,.008,.164,.113),
            (.04,-.157*w,.042,.164,.113)],sole,root,seg=32,steps=3,power=3,vertical=True)
    elif model in ('villager_cap','villager_f3'):
        toy.sneaker('Left_sneaker',(-.025,-.157*w,0),shoe,sole,accent,root)
    else:toy.boot('Left_boot',(-.025,-.157*w,0),shoe,sole,brass,root)
    if model=='villager_f3':
        warmer=[(-.025,-.157*w,.18,.125,.124),(-.016,-.157*w,.27,.142,.140),
            (.003,-.157*w,.36,.140,.140)] if polish else [(-.025,-.157*w,.18,.106,.104),
            (-.025,-.157*w,.27,.113,.108),(-.017,-.157*w,.36,.111,.103)]
        toy.loft('Pink_legwarmer',warmer,accent,root,seg=32,steps=4,vertical=True)
        if polish:
            for z in (.215,.26,.305,.35):
                cx=-.025+.028*(z-.18)/.18
                toy.loft('Legwarmer_rib',[(cx,-.157*w,z-.006,.145,.143),
                    (cx,-.157*w,z+.006,.147,.145)],accent,root,seg=32,steps=1,vertical=True)
    parts=[o for o in bpy.data.objects if o not in before and o.type=='MESH']
    leg=toy.join_parts('Left_leg',parts,ll)
    toy.active(leg);mod=leg.modifiers.new('mirror_triangles','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=mod.name)
    toy.mirror_parts([leg],lr,'Mirror_')[0].name='Right_leg'
    if model in ('villager_scarf','villager_f2'):
        toy.split_skirt('Lower_dress',[(0,0,.701,rx*.96,ry*.98),(0,0,.56,rx*1.14,ry*1.15),
            (0,0,.365,rx*1.25,ry*1.25)],cloth,ll,lr,root)
    if s['armed']:
        gp,ab=toy.armed_vinyl_arms(root,(.035,sy,1.184),cloth,cuff,skin,wood,iron,brass,
            short=model=='villager_m3',thickness=.94 if model=='villager_f3' else 1,
            clean_cuffs=polish and model in ('villager_scarf','villager_f2','villager_f3'),
            stripe_mat=cuff if polish and model=='villager_f3' else None)
        if polish:
            before=set(bpy.data.objects)
            for side in (-1,1):
                toy.box('Lock_plate',(.55,-sy+side*.044,1.198),(.132,.007,.066),brass,.008,root)
                for x in (.504,.59):toy.blob('Lock_screw',(x,-sy+side*.050,1.199),(.008,.004,.008),iron,root,seg=12,rings=8)
            toy.join_parts('Lock_plate_detail',[o for o in bpy.data.objects if o not in before and o.type=='MESH'],gp)
    else:
        al=toy.empty('ArmL',(.035,-sy,1.184),root);ar=toy.empty('ArmR',(.035,sy,1.184),root)
        before=set(bpy.data.objects)
        toy.budget(toy.sleeve('Cardigan_sleeve',[((.035,-sy,1.184),.102),((.05,-sy-.06,1.06),.105),
            ((.07,-sy-.065,.89),.082),((.105,-sy-.075,.81),.074)],root,cloth,cuff),.25)
        if polish:
            toy.loft('Shirt_sleeve_cuff',[(.105,-sy-.075,.808,.074,.074),
                (.111,-sy-.079,.776,.074,.074)],cream,root,seg=28,steps=3)
        fingers=[([(.07+i*.032,-sy-.083,.725),(.071+i*.032,-sy-.085,.67-(.018 if i in (1,2) else 0))],.015) for i in range(4)]
        hand=toy.budget(toy.glove('Grandpa_hand',(.117,-sy-.082,.741),(.075,.046,.063),fingers,
            [(.175,-sy-.055,.751),(.198,-sy-.045,.704)],root,skin),.20)
        if polish:hand.data.transform(Matrix.Scale(1.16,4))
        arm=toy.join_parts('Left_arm_and_hand',[o for o in bpy.data.objects if o not in before and o.type=='MESH'],al)
        toy.active(arm);mod=arm.modifiers.new('mirror_triangles','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=mod.name)
        toy.mirror_parts([arm],ar,'Mirror_')[0].name='Right_arm_and_hand'
        before=set(bpy.data.objects)
        tube('Walking_cane',[(.173,-sy-.047,.016),(.173,-sy-.047,.685),(.17,-sy-.047,.746)],.015,wood)
        toy.hair_lock('Cane_crook',[(.17,-sy-.047,.746),(.19,-sy-.047,.787),
            (.227,-sy-.047,.784),(.24,-sy-.047,.75)],.015,wood,root)
        if polish:
            toy.loft('Cane_rubber_foot',[(.173,-sy-.047,0,.023,.023),
                (.173,-sy-.047,.036,.021,.021)],sole,root,seg=24,steps=3,vertical=True)
        toy.join_parts('Walking_stick',[o for o in bpy.data.objects if o not in before and o.type=='MESH'],al)
    # Face: same welded vinyl construction, with different jaw/head proportions.
    female=model in ('villager_scarf','villager_f2','villager_f3')
    hz=1.422;hy=.245 if not female else (.238 if model!='villager_f3' else .218)
    hx=.209 if not female else (.202 if model!='villager_f3' else .193)
    toy.head('Head',(.023,0,hz),(hx,hy,.229 if model!='villager_f3' else .237),skin,root)
    for side in (-1,1):
        blob('Ear',(.014,side*hy,hz-.025),(.049,.032,.062),skin)
        inner=toy.material('ear_inner_'+str(side),s['skin'],.78)
        blob('Ear_inner',(.045,side*(hy+.020),hz-.023),(.023,.009,.033),inner)
        eyey=side*(.089 if model!='villager_f3' else .081)
        toy.eye('Eye',(.218,eyey,hz+.052),white,iris,black,root,size=.049 if not female else .052)
        toy.hair_lock('Brow',[(.203,side*.037,hz+.123),(.198,side*.081,hz+.143),
            (.181,side*.122,hz+.129)],.024 if model=='villager_old' else (.017 if female else .022),hair,root)
        if female:
            tube('Upper_eyelash',[(.234,eyey-side*.03,hz+.081),(.237,eyey,hz+.103),
                (.228,eyey+side*.038,hz+.088)],.005,black)
            if polish:
                blush=toy.material('cheek_blush_'+str(side),'dc9986',.8)
                blob('Rosy_cheek',(.218,side*.129,hz-.044),(.010,.032,.019),blush)
        elif polish and model=='villager_old':
            tube('Under_eye_fold',[(.211,side*.058,hz+.011),(.214,side*.088,hz+.005),
                (.193,side*.118,hz+.012)],.004,skin)
    nose_scale=(.076,.062,.052) if model=='villager_old' else ((.062,.052,.046) if not female else (.047,.045,.037))
    blob('Nose',(.259 if not female else .251,0,hz+.008),nose_scale,skin)
    tube('Mouth',[(.220,-.043,hz-.112),(.236,0,hz-.119),(.220,.043,hz-.112)],.005,lip if female else wood)
    if polish and model in ('villager_f2','villager_f3'):
        blob('Upper_lip',(.240,0,hz-.111),(.010,.034,.010),lip)
        blob('Lip_lower',(.242,0,hz-.123),(.011,.030,.009),lip)
        if model=='villager_f3':box('Smile_teeth',(.250,0,hz-.116),(.008,.039,.006),white,.002)
    if model in ('villager_cap','villager_m3','villager_old'):
        for side in (-1,1):
            controls_stache=[ (.252,side*.016,hz-.033,.010,.023),
                (.269,side*.057,hz-.045,.034,.044),(.249,side*.111,hz-.066,.034,.042),
                (.232,side*.137,hz-.09,.005,.008)]
            if polish and model=='villager_old':
                controls_stache=[(.252,side*.017,hz-.033,.015,.033),(.280,side*.065,hz-.052,.046,.059),
                    (.268,side*.125,hz-.086,.042,.058),(.249,side*.148,hz-.127,.003,.006)]
            toy.loft('Moustache',controls_stache,hair,root,seg=24,steps=5,ref=(1,0,0))
    # Hair is sculpted locks instead of little independent beads.
    if model=='villager_old':
        for side in (-1,1):
            for i in range(5):
                toy.hair_lock('White_side_hair',[(-.08-i*.02,side*(hy-.012),hz+.11-i*.028),
                    (-.12-i*.018,side*(hy-.005),hz+.085-i*.028)],.037,hair,root)
        blob('Back_white_hair',(-.171,0,hz+.015),(.062,.197,.121),hair)
        toy.glasses('Gold_glasses',[(.252,-.089,hz+.052),(.252,.089,hz+.052)],brass,root,radius=.057)
        for side in (-1,1):tube('Glasses_temple',[(.252,side*.135,hz+.052),(.045,side*.247,hz+.052)],.005,brass)
        tube('Pipe_stem',[(.239,-.035,hz-.114),(.312,-.069,hz-.133),(.36,-.089,hz-.141)],.008,iron)
        blob('Pipe_bowl',(.37,-.089,hz-.118),(.023,.025,.036),wood)
        toy.ring('Pipe_bowl_rim',(.37,-.089,hz-.086),.020,.021,.004,iron,root,plane='XY',segments=24)
    elif model=='villager_cap':
        for side in (-1,1):
            for i in range(4):
                toy.hair_lock('Cap_side_hair',[(-.075-i*.033,side*(hy-.019-i*.014),hz+.115-i*.025),
                    (-.085-i*.033,side*(hy-.006-i*.014),hz+.048-i*.025)],.039,hair,root)
        toy.loft('Cap_crown',[(0,0,1.565,.207,.251),(-.004,0,1.62,.213,.253),
            (-.02,0,1.69,.16,.202),(-.025,0,1.735,.052,.074),(-.025,0,1.740,.002,.002)],
            cloth,root,seg=48,steps=4,vertical=True)
        toy.loft('Cream_cap_visor',[(.13,0,1.565,.212,.009),(.24,0,1.557,.224,.009),
            (.34,0,1.540,.182,.009),(.40,0,1.529,.078,.005)],cream,root,seg=32,steps=4,ref=(0,0,1))
        red=toy.material('cap_badge_red','c8322d',.73)
        badge=box('Cap_red_badge',(.205,0,1.647),(.020,.084,.046),red,.007);badge.rotation_euler.y=-.25
        blob('Cap_button',(-.025,0,1.743),(.016,.017,.011),cloth)
        if polish:
            for a in (0,math.pi/2,math.pi,3*math.pi/2):
                tube('Cap_panel_seam',[(.209*math.cos(a),.254*math.sin(a),1.567),
                    (.162*math.cos(a)-.02,.204*math.sin(a),1.69),(-.025,0,1.741)],.002,cuff)
    elif model=='villager_scarf':
        navy=toy.material('headscarf_navy','1f2f6a',.84)
        sides=toy.open_garment('Headscarf_sides',[(1.225,.129,.160,.70,-.047),(1.37,.216,.251,1.1,-.025),
            (1.53,.225,.263,1.12,-.023),(1.61,.189,.232,.78,-.017)],navy,root,thickness=.018)
        crown=toy.loft('Headscarf_crown',[(-.015,0,1.56,.197,.248),(-.025,0,1.63,.201,.247),
            (-.031,0,1.69,.128,.175),(-.03,0,1.718,.003,.003)],navy,root,seg=40,steps=4,vertical=True)
        blob('Scarf_knot',(.164,0,1.237),(.037,.049,.033),navy)
        for side in (-1,1):
            toy.loft('Scarf_tie',[(.159,side*.014,1.24,.012,.023),(.167,side*.059,1.193,.017,.034),
                (.171,side*.087,1.162,.003,.014)],navy,root,seg=20,steps=3,vertical=True)
            blob('Pearl_earring',(.025,side*(hy+.018),hz-.092),(.018,.012,.023),white)
        if polish:
            hood=toy.union('Headscarf_sculpt',[sides,crown],navy,voxel=.004,ratio=.30,parent=root)
            toy.hair_lock('Gray_fringe_left',[(.111,-.085,1.618),(.176,-.107,1.595),(.169,-.168,1.531)],.040,hair,root)
            toy.hair_lock('Gray_fringe_right',[(.112,.016,1.650),(.179,.068,1.613),(.167,.151,1.545)],.039,hair,root)
            bpy.context.view_layer.update()
            # Thin discs sit on ray-cast scarf surfaces, never floating beads.
            for z in (1.41,1.51,1.61,1.66):
                for j in range(9):
                    a=1.17+j*(2*math.pi-2.34)/8
                    hit,p,n,_=hood.ray_cast(Vector((.50*math.cos(a),.55*math.sin(a),z)),Vector((-math.cos(a),-math.sin(a),0)))
                    if hit:
                        o=toy.blob('Scarf_cream_dot',tuple(p+n*.0015),(.010,.010,.0018),cream,root,seg=16,rings=8)
                        o.rotation_euler=n.to_track_quat('Z','Y').to_euler()
    else:
        blob('Hair_back',(-.122,0,hz+.045),(.135,hy+.01,.218),hair)
        for side in (-1,1):
            for i in range(4):
                y=side*(.066+i*.04)
                toy.hair_lock('Swept_fringe',[(.032,y,1.67),(.124,y,1.647),(.164,y+side*.018,1.592)],
                    .040 if model=='villager_m3' else .036,hair,root)
            for i in range(3):
                toy.hair_lock('Side_lock',[(-.004-i*.045,side*(hy-.007),1.53),
                    (-.051-i*.040,side*(hy+.009),1.38 if model=='villager_m3' else 1.40)],.039,hair,root)
        if model=='villager_m3':
            if polish:
                blob('Mullet_crown_mass',(-.003,0,1.615),(.188,.216,.091),hair)
                for j in range(5):
                    o=blob('Swept_crown_lobe',(.055,-.14+j*.067,1.665+(.022 if j in (1,2) else 0)),(.121,.061,.064),hair)
                    o.rotation_euler.z=-.30;o.rotation_euler.y=-.12
                toy.hair_lock('Mullet_cowlick',[(.064,-.023,1.642),(.106,-.037,1.716),(.066,-.012,1.73)],.032,hair,root)
            for side in (-1,1):
                for j in range(4):
                    toy.hair_lock('Mullet_lock',[(-.15-j*.013,side*(.08+j*.035),1.56),
                        (-.204-j*.003,side*(.10+j*.031),1.39),(-.189,side*(.12+j*.025),1.258)],.044,hair,root)
            toy.ring('Rocker_earring',(.027,-hy-.033,hz-.091),.020,.027,.004,brass,root,plane='XZ',segments=24)
        elif model=='villager_f2':
            if polish:
                blob('Rolled_crown',(-.01,0,1.622),(.198,.224,.101),hair)
            for j in range(9):
                a=2*math.pi*j/9;xx=-.026+.15*math.cos(a);yy=.195*math.sin(a)
                zz=1.639+.052*(1-abs(math.sin(a)))
                if polish:
                    axis=Vector((math.cos(a),math.sin(a),.2)).normalized()
                    toy.hollow_roller('Blue_curler',(xx,yy,zz),axis,.14,.031,.021,accent,root)
                    blob('Rolled_hair',(xx,yy,zz),(.052,.052,.043),hair)
                else:
                    toy.loft('Blue_curler',[(xx,yy-.032,zz,.027,.027),(xx,yy+.032,zz,.027,.027)],accent,root,
                        seg=20,steps=2,ref=(1,0,0))
                    for dy in (-.033,.033):toy.ring('Curler_rim',(xx,yy+dy,zz),.025,.025,.004,cream,root,plane='XZ',segments=20)
                if polish:
                    tube('Curler_pin',[(xx+.025,yy-.035,zz),(xx+.031,yy,zz+.015),(xx+.025,yy+.035,zz)],.004,cream)
            for side in (-1,1):toy.ring('Housecoat_earring',(.029,side*(hy+.035),hz-.091),.019,.025,.004,brass,root,plane='XZ',segments=24)
        else:
            # High side ponytail creates a distinct asymmetric silhouette.
            if polish:
                blob('Pony_crown',(-.012,0,1.620),(.191,.205,.104),hair)
                blob('High_pony_volume',(-.104,.212,1.728),(.102,.100,.113),hair)
                for j in range(3):
                    toy.hair_lock('Pony_flow',[(-.105+j*.023,.22,1.731),(-.15+j*.02,.30,1.777),
                        (-.231+j*.026,.353,1.645),(-.240+j*.025,.343,1.468),(-.189+j*.018,.314,1.401)],.052,hair,root)
            blob('Ponytail_base',(-.12,.177,1.655),(.069,.074,.075),hair)
            toy.hair_lock('High_side_ponytail',[(-.13,.206,1.662),(-.174,.307,1.65),
                (-.226,.363,1.49),(-.188,.345,1.355)],.073,hair,root)
            toy.ring('Ponytail_tie',(-.134,.23,1.65),.064,.062,.014,accent,root,plane='XZ',segments=28)
            band=[(.084,-.218,1.49),(.074,-.197,1.613),(.036,-.13,1.714),(-.005,0,1.739),
                (.036,.13,1.714),(.074,.197,1.613),(.084,.218,1.49)] if polish else [(.045,-.215,1.477),
                (.062,-.196,1.574),(.038,-.128,1.655),(.012,0,1.69),(.038,.128,1.655),
                (.062,.196,1.574),(.045,.215,1.477)]
            tube('Pink_headband',band,.021 if polish else .019,accent)
            for side in (-1,1):toy.ring('Big_hoop_earring',(.031,side*(hy+.032),hz-.12),.025,.037,.005,brass,root,plane='XZ',segments=28)
    # Character-specific garments retain the legacy colors and accessories.
    if model=='villager_cap':
        teal=toy.material('tracksuit_teal','1c9aa0',.80)
        if polish:
            # Two continuous shared-vertex boundaries form a real chevron.
            bpy.data.objects.remove(torso,do_unlink=True)
            levels=[.692,.728,.82,.895,.955,1.008,1.10,1.17,1.215]
            verts=[];faces=[];N=64
            for k,level in enumerate(levels):
                for j in range(N):
                    a=2*math.pi*j/N
                    z=level+(.115*abs(math.sin(a)) if k in (4,5) else 0)
                    if k==6:z=1.15+.025*abs(math.sin(a))
                    if k==7:z=1.17+.025*abs(math.sin(a))
                    c=next((i for i in range(len(controls)-1) if controls[i][2]<=z<=controls[i+1][2]),len(controls)-2)
                    t=max(0,min(1,(z-controls[c][2])/(controls[c+1][2]-controls[c][2])))
                    p=toy.catmull(controls[max(0,c-1)],controls[c],controls[c+1],controls[min(len(controls)-1,c+2)],t)
                    verts.append((p[0]+p[3]*math.cos(a),p[4]*math.sin(a),z))
            for k in range(len(levels)-1):
                for j in range(N):faces.append((k*N+j,k*N+(j+1)%N,(k+1)*N+(j+1)%N,(k+1)*N+j))
            faces += [tuple(reversed(range(N))),tuple((len(levels)-1)*N+j for j in range(N))]
            torso=toy.mesh('Torso',verts,faces,cloth,root)
            torso.data.materials.append(teal);torso.data.materials.append(cream)
            for p in torso.data.polygons:
                ring=p.index//N
                if ring==4:p.material_index=2
                elif ring in (5,6,7):p.material_index=1
        else:
            torso.data.materials.append(teal);torso.data.materials.append(cream)
            for p in torso.data.polygons:
                v=[torso.data.vertices[i].co for i in p.vertices]
                zz=sum(p.z for p in v)/len(v);yy=sum(abs(p.y) for p in v)/len(v)
                chevron=1.03+.33*yy
                if zz>chevron:p.material_index=1
                if abs(zz-chevron)<.026:p.material_index=2
        toy.loft('Tracksuit_hem',[(0,0,.686,rx*.91,ry*.95),(0,0,.721,rx*.98,ry*.99)],cuff,root,seg=48,steps=3,vertical=True)
        tube('Jacket_zip',[(rx*.91+.011,0,.708),(rx*1.07,0,.88),(rx+.011,0,1.015),(.174,0,1.13)],.006,cream)
        toy.open_garment('Stand_collar',[(1.17,.12,.139,.6,.025),(1.235,.105,.132,.55,.028)],cloth,root,segments=32)
        if polish:
            for side in (-1,1):tube('Jacket_pocket_welt',[(.21,side*.14,.765),(.229,side*.17,.83)],.007,cuff)
    elif model in ('villager_m3','villager_old'):
        outer=toy.material('denim_vest','4a6aa0',.82) if model=='villager_m3' else cloth
        if model=='villager_old':
            torso.data.materials[0]=toy.material('shirt_sage','cfd6c8',.78)
        toy.open_garment('Open_denim_vest' if model=='villager_m3' else 'Open_cardigan',
            [(.697,rx+.02,ry+.02,.58,0),(.85,rx*1.09,ry*1.08,.54,0),
             (1.04,rx*1.04,ry*1.07,.57,.01),(1.185,.167,.225,.78,.025),(1.23,.112,.139,.80,.025)],outer,root)
        for side in (-1,1):
            toy.loft('Garment_lapel',[(.14,side*.087,1.219,.012,.032),(.199,side*.123,1.115,.016,.039),
                (.237,side*.147,.982,.009,.032)],outer,root,seg=20,steps=4,vertical=True)
            if polish:
                p=box('Patch_pocket',(.202,side*.174,.833),(.025,.099,.089),outer,.010);p.rotation_euler.z=side*.35
        if model=='villager_m3':
            for j,col in enumerate(('c8322d','f2f0ea','d1a63a')):
                patch=toy.material('band_patch_'+str(j),col,.82)
                p=box('Band_patch',(.224,-.145,1.03-j*.075) if polish else (.169,-.214,1.12-j*.075),(.024,.045,.040),patch,.005);p.rotation_euler.z=-.30 if polish else -.65
            if polish:
                toy.open_garment('Vest_hem',[(.695,rx+.029,ry+.028,.58,0),(.735,rx+.030,ry+.025,.57,0)],outer,root,segments=40)
                belt=toy.material('rocker_leather_belt','1a1410',.75)
                toy.loft('Black_leather_belt',[(0,0,.686,rx*.93,ry*.95),(0,0,.718,rx*.99,ry)],belt,root,seg=40,steps=2,vertical=True)
                box('Rocker_belt_buckle',(rx+.023,0,.701),(.018,.063,.046),brass,.006)
                box('Rocker_buckle_inset',(rx+.034,0,.701),(.006,.041,.026),belt,.005)
                for z in (.81,.895,.98):blob('Vest_brass_button',(rx*.94,.145,z),(.010,.012,.012),brass)
        else:
            for z in (.765,.855,.945):blob('Cardigan_button',(rx*1.065,0,z),(.013,.012,.012),wood)
            if polish:
                belt=toy.material('grandpa_leather_belt','503629',.78)
                toy.loft('Grandpa_belt',[(0,0,.687,rx*.94,ry*.97),(0,0,.720,rx*1.01,ry*1.015)],belt,root,seg=40,steps=2,vertical=True)
                box('Grandpa_buckle',(rx+.025,0,.702),(.018,.068,.047),brass,.007)
                box('Grandpa_buckle_inset',(rx+.036,0,.702),(.005,.045,.028),belt,.005)
                for side in (-1,1):
                    collar=box('Sage_shirt_collar',(.149,side*.059,1.219),(.036,.066,.090),torso.data.materials[0],.009)
                    collar.rotation_euler.x=side*.40;collar.rotation_euler.y=-.30
                toy.open_garment('Cardigan_ribbed_hem',[(.697,rx+.028,ry+.025,.58,0),
                    (.731,rx+.026,ry+.025,.56,0)],cuff,root,segments=40)
    elif model=='villager_scarf':
        # Bib on torso; apron below waist is leg-attached, like the dress.
        if polish:
            toy.front_panel('Apron_bib',[(.704,rx*.96+.018,ry*.98+.018,0),
                (.85,rx*1.04+.020,ry*1.04+.020,.002),(1.045,rx*.96+.018,ry*.97+.018,.012),
                (1.17,.164,.167,.021)],cream,root,arc=.72)
            panel=toy.front_panel('Lower_apron',[(.378,rx*1.245+.018,ry*1.245+.018,0),
                (.56,rx*1.14+.019,ry*1.15+.019,0),(.699,rx*.96+.018,ry*.98+.018,0)],cream,root,arc=.75)
            toy.split_panel(panel,ll,lr,'Lower_apron')
            pocket=toy.front_panel('Lower_apron_pocket',[(.468,rx*1.20+.036,ry*1.20+.031,0),
                (.579,rx*1.13+.036,ry*1.13+.031,0)],cream,root,arc=.22,segments=12)
            toy.split_panel(pocket,ll,lr,'Lower_apron_pocket')
            toy.loft('Apron_waist_tie',[(0,0,.705,rx+.020,ry+.013),(0,0,.731,rx+.021,ry+.014)],cream,root,seg=48,steps=2,vertical=True)
            blob('Apron_back_knot',(-rx-.028,0,.72),(.030,.031,.030),cream)
            for side in (-1,1):blob('Apron_back_bow',(-rx-.030,side*.054,.72),(.025,.052,.026),cream)
        else:
            toy.loft('Apron_bib',[(.185,0,1.17,.013,.078),(.228,0,1.045,.018,.128),
                (.260,0,.85,.016,.196),(.246,0,.704,.015,.205)],cream,root,seg=32,steps=4,vertical=True)
            toy.split_skirt('Lower_apron',[(.244,0,.699,.021,.200),(.297,0,.55,.021,.244),
                (.329,0,.378,.018,.248)],cream,ll,lr,root)
        for side in (-1,1):tube('Apron_strap',[(.192,side*.064,1.167),(.082,side*.106,1.23),(-.04,side*.13,1.223)],.015,cream)
        if polish:
            # Decorative six-petal flowers placed on rear/side dress, away from apron.
            floral=toy.material('dress_flower_cream','f4ece0',.84);green=toy.material('dress_leaf','6a9a5a',.84)
            for side in (-1,1):
                for z in (.78,.94,1.08):
                    center=Vector((-.035,side*(ry+.006),z))
                    toy.blob('Flower_center',tuple(center),(.011,.005,.011),green,root,seg=10,rings=6)
                    for j in range(5):
                        a=j*2*math.pi/5
                        toy.blob('Flower_petal',tuple(center+Vector((.019*math.cos(a),0,.019*math.sin(a)))),(.012,.005,.012),floral,root,seg=10,rings=6)
            # Sparse, mirrored skirt flowers are themselves lower-half geometry.
            left_dress=bpy.data.objects['Lower_dress_L'];bpy.context.view_layer.update();before=set(bpy.data.objects)
            for z in (.45,.57):
                for a in (-1.13,-1.88,-2.58):
                    world_origin=Vector((.6*math.cos(a),.6*math.sin(a),z))
                    hit,p,n,_=left_dress.ray_cast(left_dress.matrix_world.inverted()@world_origin,Vector((-math.cos(a),-math.sin(a),0)))
                    if not hit:continue
                    center=left_dress.matrix_world@p+n*.002;u=Vector((0,0,1));v=n.cross(u).normalized()
                    toy.blob('Skirt_flower_center',tuple(center),(.010,.010,.010),green,root,seg=10,rings=6)
                    for j in range(5):
                        theta=j*2*math.pi/5;pos=center+(u*math.cos(theta)+v*math.sin(theta))*.019
                        toy.blob('Skirt_flower_petal',tuple(pos),(.011,.011,.011),floral,root,seg=10,rings=6)
            parts=[o for o in bpy.data.objects if o not in before and o.type=='MESH']
            if parts:
                flowers=toy.join_parts('Lower_flowers_L',parts,ll)
                toy.active(flowers);mod=flowers.modifiers.new('mirror_triangles','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=mod.name)
                toy.mirror_parts([flowers],lr,'Mirror_')[0].name='Lower_flowers_R'
    elif model=='villager_f2':
        for side in (-1,1):
            toy.loft('Housecoat_shawl_collar',[(.13,side*.062,1.223,.024,.037),(.213,side*.102,1.104,.029,.037),
                (.246,side*.080,.94,.020,.027)],cuff,root,seg=20,steps=4,vertical=True)
        sash=toy.material('housecoat_sash','c25a88',.81)
        toy.loft('Waist_sash',[(0,0,.711,rx*1.03,ry*1.04),(0,0,.747,rx*1.04,ry*1.04)],sash,root,seg=48,steps=2,vertical=True)
        blob('Bow_knot',(rx*1.08,0,.73),(.022,.025,.026),sash)
        for side in (-1,1):blob('Bow_loop',(rx*1.08,side*.046,.73),(.022,.044,.028),sash)
        if polish:
            box('Housecoat_patch_pocket',(.213,-.148,.857),(.027,.090,.089),cuff,.011).rotation_euler.z=-.38
            tube('Housecoat_front_seam',[(rx*1.045,0,.78),(rx*1.06,0,.87),(.218,0,1.035)],.004,sash)
    else:
        # Crisp navy stripes assigned by analytic ring rows, no textures.
        torso.data.materials.append(cuff)
        for p in torso.data.polygons:
            z=sum(torso.data.vertices[i].co.z for i in p.vertices)/len(p.vertices)
            if int((z-.70)/.067)%2==0:p.material_index=1
        red=toy.material('red_leather_belt','c8322d',.78)
        toy.loft('Red_belt',[(0,0,.689,rx*.93,ry*.95),(0,0,.720,rx*.99,ry)],red,root,seg=40,steps=2,vertical=True)
        box('Belt_buckle',(.214,0,.704),(.020,.055,.044),brass,.006)
        box('Belt_buckle_inset',(.226,0,.704),(.005,.032,.024),red,.004)
        if polish:
            stitch=tube('Jeans_pocket_stitch',[(.111,-.121,.648),(.105,-.182,.608),(.064,-.219,.586)],.003,cream)
            stitch=toy.join_parts('Lower_pocket_L',[stitch],ll)
            toy.active(stitch);mod=stitch.modifiers.new('mirror_triangles','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=mod.name)
            toy.mirror_parts([stitch],lr,'Mirror_')[0].name='Lower_pocket_R'
    # Keep width expressive; normalize only vertical size (weapon X origins fixed).
    if s['armed']:ab.rotation_euler.y=-math.pi/2
    bpy.context.view_layer.update()
    meshes=[o for o in root.children_recursive if o.type=='MESH']
    parentage=[(o,o.parent) for o in meshes]
    top=max((o.matrix_world@v.co).z for o in meshes for v in o.data.vertices)
    bottom=min((o.matrix_world@v.co).z for o in meshes for v in o.data.vertices)
    assert abs(bottom)<.001,bottom
    factor=s['height']/top
    # Bake vertical scaling in world space, preserving identity pivot rotations.
    worlds={o:o.matrix_world.copy() for o in meshes}
    for o in meshes:
        transform=worlds[o]
        for v in o.data.vertices:
            p=transform@v.co
            if polish and model=='villager_old':p.x+=.065*max(0,p.z-.70)**1.2
            p.z*=factor;v.co=p
        o.parent=None;o.matrix_basis=Matrix.Identity(4)
    pivots=[o for o in root.children if o.type=='EMPTY']
    for pivot in pivots:
        if polish and model=='villager_old':pivot.location.x+=.065*max(0,pivot.location.z-.70)**1.2
        pivot.location.z*=factor
    bpy.context.view_layer.update()
    # Restore recorded parents and original stock/barrel origins.
    # Parent map is captured before detaching in the companion list below.
    for o,parent in parentage:
        o.parent=parent
        origin=Vector((.45,0,0)) if o.name=='stock' else (Vector((.95,0,0)) if o.name=='barrel' else Vector((0,0,0)))
        o.location=origin
        bpy.context.view_layer.update()
        o.data.transform(o.matrix_world.inverted())
    if s['armed']:ab.rotation_euler.y=0
    tris=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
    # Preserve leg reflection by decimating torso/head/arms only when necessary.
    if tris>38000:
        protected=('Left_leg','Right_leg','Lower_','Firing_cuff','Support_cuff')
        if polish and model=='villager_f3':protected+=('Torso','Firing_striped_sleeve','Support_striped_sleeve')
        editable=[o for o in meshes if not o.name.startswith(protected)]
        fixed=tris-sum(len(p.vertices)-2 for o in editable for p in o.data.polygons)
        assert fixed<37000,('protected geometry exceeds budget; reduce its sampling',fixed)
        ratio=(37000-fixed)/(tris-fixed)
        for o in editable:toy.budget(o,ratio)
    tris=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons);assert tris<=40000,tris
    bpy.ops.object.select_all(action='DESELECT');root.select_set(True)
    for o in root.children_recursive:o.select_set(True)
    bpy.context.view_layer.objects.active=root
    out=BASE/'assets/models_codex'/f'{model}_codex.glb'
    bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',use_selection=True,export_yup=True,export_apply=True)
    shutil.copy2(out,dest/f'{model}_codex_r{rnd}.glb')
    for filename in ('villagers.py',f'make_{model}.py','toylib.py','verify_chars.py','render_chars.py','compare_chars.py'):
        source=BASE/'tools/codex'/filename
        if source.exists():shutil.copy2(source,dest/(source.stem+'_snapshot.txt'))
    (dest/'model_stats.json').write_text(json.dumps({'model':model,'round':rnd,'triangles':tris,
        'height_m':s['height'],'vertical_scale':factor,'armed':s['armed'],
        'pivot_positions_blender':{o.name:list(o.location) for o in pivots}},indent=2)+'\n')
    print('VILLAGER_EXPORT',model,rnd,tris,flush=True)
