# Chão animado das 11 formas no Blender (espelha src/shared/Config/GroundFxConfig.luau + Logic/GroundFx.luau).
# Rodar na cena "Todos" (raízes com o nome da forma). Mancha fixa + rajadas curvas + material subindo.
import bpy, bmesh, math, random, mathutils

FPS, END, STEP = 24, 288, 2
GOLD = 2.399963229728653
F = {  # nome: (Scale, Seed, Patch(Count,Holes,BiasX,BiasZ,Color,Transp), Streak(Count,Sec,Color,Broken,Glow), Rise(Count,Sec,Color,Neon,Size,Shape,Opposite,Height))
 "Breeze": (1.5,11,(12,3,0,0,(196,190,176),.45),(2,1.8,(232,240,237),0,0),(3,1.6,(214,208,194),0,.1,"Cube",0,.55)),
 "Dust Devil": (1.4,23,(18,3,-1,.3,(190,132,70),.3),(3,1.5,(255,229,163),0,0),(6,1.5,(214,156,84),0,.12,"Cube",1,.7)),
 "Tornado": (1.4,37,(20,3,0,0,(150,138,120),.35),(3,1.4,(220,227,230),0,0),(5,1.5,(160,148,130),0,.12,"Cube",0,.7)),
 "Supertornado": (1.4,41,(22,4,0,0,(120,114,132),.3),(3,1.3,(188,155,234),0,0),(6,1.4,(138,128,150),0,.13,"Cube",0,.75)),
 "Hurricane": (1.3,53,(22,4,0,0,(96,122,168),.35),(3,1.3,(169,214,247),1,0),(6,1.4,(150,176,210),0,.12,"Cube",0,.75)),
 "Typhoon": (1.5,67,(20,4,0,0,(90,190,200),.4),(4,1.5,(239,252,249),1,0),(7,1.3,(220,250,248),0,.07,"Drop",0,.9)),
 "Firenado": (1.4,71,(22,4,0,0,(58,52,54),.2),(3,1.2,(92,77,79),0,0),(9,1.3,(255,150,50),1,.06,"Ember",0,1)),
 "Void Storm": (1.3,83,(22,4,0,0,(52,34,70),.25),(3,1.3,(220,120,255),0,1),(7,1.5,(190,100,255),1,.07,"Ember",0,.9)),
 "Ash Twister": (1.4,97,(24,4,0,0,(150,148,146),.3),(3,1.5,(200,198,196),0,0),(8,1.7,(190,186,180),0,.09,"Cube",0,.95)),
 "Maelstrom": (1.4,101,(24,4,0,0,(40,96,140),.35),(4,1.4,(234,246,251),1,0),(8,1.3,(190,230,250),0,.08,"Drop",0,1)),
 "Obsidian Fang": (1.2,131,(24,4,0,0,(52,42,60),.2),(3,1.3,(200,110,255),0,1),(8,1.4,(255,90,220),1,.07,"Ember",0,1)),
 "Reefbreaker": (1.4,113,(24,4,.5,0,(60,170,150),.35),(4,1.4,(242,251,250),1,0),(8,1.3,(124,255,196),0,.08,"Drop",1,1)),
}
def lin(c): return tuple((v/255)**2.2 for v in c)+(1,)
def smooth(x): t=min(1,max(0,x)); return t*t*(3-2*t)
def mat(name,c,emit=0,alpha=1):
    m=bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes=True
    b=m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value=lin(c)
    b.inputs["Roughness"].default_value=.8
    if emit:
        b.inputs["Emission Color"].default_value=lin(c); b.inputs["Emission Strength"].default_value=emit
    if alpha<1:
        b.inputs["Alpha"].default_value=alpha; m.surface_render_method='BLENDED'
    return m
def shape(kind):
    n="GFX_"+kind
    if n in bpy.data.meshes: return bpy.data.meshes[n]
    me=bpy.data.meshes.new(n); bm=bmesh.new()
    if kind=="Cube": bmesh.ops.create_cube(bm,size=1)
    elif kind=="Wedge":
        bmesh.ops.create_cube(bm,size=1)
        for v in bm.verts:
            if v.co.x>0 and v.co.z>0: v.co.z=-.5
    elif kind=="Streak": bmesh.ops.create_cube(bm,size=1)
    elif kind=="Drop": bmesh.ops.create_uvsphere(bm,u_segments=8,v_segments=6,radius=.5)
    else: bmesh.ops.create_icosphere(bm,subdivisions=1,radius=.5)
    bm.to_mesh(me); bm.free(); me.materials.append(None); return me
def lowwidth(root):
    ms=[o for o in root.children_recursive if o.type=='MESH']
    pts=[o.matrix_world@v.co for o in ms for v in o.data.vertices]
    z0=min(p.z for p in pts); H=max(p.z for p in pts)-z0
    cx=(min(p.x for p in pts)+max(p.x for p in pts))/2; cy=(min(p.y for p in pts)+max(p.y for p in pts))/2
    zl=z0+.55*H
    w=max((math.hypot(p.x-cx,p.y-cy) for p in pts if abs(p.z-zl)<.06*H),default=H*.2)
    return cx,cy,z0,w,H
def key(o,f):
    o.keyframe_insert("location",frame=f); o.keyframe_insert("scale",frame=f)
def build(name):
    root=bpy.data.objects[name]; Sc,seed,P,S,Ri=F[name]
    cx,cy,z0,w,H=lowwidth(root); R=w*Sc
    rng=random.Random(seed)
    colname="Chao_"+name
    col=bpy.data.collections.get(colname) or bpy.data.collections.new(colname)
    if col.name not in [c.name for c in bpy.context.scene.collection.children]: bpy.context.scene.collection.children.link(col)
    for o in list(col.objects): bpy.data.objects.remove(o)
    base=bpy.data.objects.new(colname+"_centro",None); col.objects.link(base); base.location=(cx,cy,z0)
    def mk(n,kind,m,parent=base):
        o=bpy.data.objects.new(n,shape(kind)); o.material_slots[0].link='OBJECT'; o.material_slots[0].material=m
        col.objects.link(o); o.parent=parent; return o
    cnt,holes,bx,bz,pc,pt=P
    pm=mat("GFX_%s_patch"%name,pc,alpha=1-pt)
    hs=[(math.cos(a:=rng.random()*6.283)*(d:=.3+.5*rng.random()),-math.sin(a)*d) for _ in range(holes)]
    made=0;tries=0
    while made<cnt and tries<cnt*40:
        tries+=1; i=tries; u=(i*.6180339887)%1; d=1.12*u**.62; a=i*GOLD+rng.random()*.5
        x=math.cos(a)*d+bx*.22*(1-d/1.12); z=-math.sin(a)*d+bz*.22*(1-d/1.12)
        sz=(.13+.2*rng.random())*(1-.45*d/1.12)
        if any(math.hypot(x-h[0],z-h[1])<.17+sz*.45 for h in hs): continue
        asp=.5+rng.random()*.9; yaw=rng.random()*6.283; wedge=rng.random()<.35
        o=mk("patch%d"%made,"Wedge" if wedge else "Cube",pm)
        o.location=(x*R,-z*R,.02); o.rotation_euler=(0,0,yaw); o.scale=(sz*R,sz*R*asp,.05); made+=1
    # rajadas
    sc,sec,scol,broken,glow=S
    sm=mat("GFX_%s_streak"%name,scol,emit=3 if glow else .6)
    per=max(6,round(sec*FPS))
    for k in range(sc):
        segs=[]
        for j in range(5):
            if broken and j%2==1: continue
            o=mk("rajada%d_%d"%(k,j),"Streak",sm); segs.append((j,o))
        off=rng.randrange(per); path=None; last=-1
        for f in range(1,END+1,STEP):
            cyc=(f+off)//per
            if cyc!=last:
                last=cyc; path=(rng.random()*6.283,1.3+rng.random()*.5,.9+rng.random()*.25,.35+rng.random()*.15)
            t=((f+off)%per)/per; A0,Sw,r0,r1=path
            for j,o in segs:
                tt=t-j*.05
                if tt<0: o.scale=(.001,.001,.001); o.location=(0,0,-9); key(o,f); continue
                a=A0+Sw*tt; r=r0+(r1-r0)*tt**1.15
                al=smooth(tt/.2)*(1-smooth((tt-.55)/.45)); lift=smooth((tt-.6)/.4)
                o.location=(math.cos(a)*r*R,math.sin(a)*r*R,.04+lift*.08*R)
                o.rotation_euler=(0,0,a+1.5708)
                s=max(.001,al); o.scale=(.14*R*s,.03*R*s,.015*R*s); key(o,f)
    # material subindo
    rc,rsec,rcol,neon,rsz,shp,opp,rh=Ri
    rm=mat("GFX_%s_rise"%name,rcol,emit=4 if neon else 0)
    per=max(6,round(rsec*FPS))
    for k in range(rc):
        o=mk("sobe%d"%k,{"Cube":"Cube","Drop":"Drop"}.get(shp,"Ember"),rm)
        off=rng.randrange(per); path=None; last=-1
        for f in range(1,END+1,STEP):
            cyc=(f+off)//per
            if cyc!=last:
                last=cyc; a0=rng.random()*6.283
                if opp: a0=(math.pi if bx<=0 else 0)+(rng.random()-.5)*1.4
                path=(a0,2.0,.9+rng.random()*.2,.38)
            t=((f+off)%per)/per; A0,Turn,r0,r1=path
            a=A0+Turn*t; r=r0+(r1-r0)*smooth(t); y=rh*smooth(t)**.8
            al=smooth(t/.14)*(1-smooth((t-.62)/.38)); sc_=(.55+.45*smooth(t/.3))*al
            o.location=(math.cos(a)*r*R,math.sin(a)*r*R,.04+y*R)
            s=max(.001,rsz*R*0.7*sc_); o.scale=(s,s,s*(1.4 if shp=="Drop" else 1)); key(o,f)
    return (name,round(R,2),made)
