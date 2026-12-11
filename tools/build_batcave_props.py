"""Original stylized backup models. No third-party Batman meshes are downloaded.
Blender coordinates are Z-up; export normalized props for the Godot asset engine.
"""
import bpy, math, pathlib
from mathutils import Vector
out=pathlib.Path("models");out.mkdir(exist_ok=True)
def reset():
    bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
def mat(name,rgb,metal=0,rough=.45):
    m=bpy.data.materials.new(name);m.diffuse_color=(*rgb,1);m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value=(*rgb,1)
    p.inputs["Metallic"].default_value=metal;p.inputs["Roughness"].default_value=rough
    return m
def finish(o,m):
    o.data.materials.append(m)
    return o
def ell(name,pos,scale,m):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,location=pos)
    o=bpy.context.object;o.name=name;o.scale=scale
    for p in o.data.polygons:p.use_smooth=True
    return finish(o,m)
def cyl(name,pos,r,depth,m,rot=(0,0,0),vertices=32):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=r,depth=depth,location=pos,rotation=rot)
    o=bpy.context.object;o.name=name;return finish(o,m)
def taper(name,a,b,r1,r2,m):
    a,b=Vector(a),Vector(b);v=b-a
    bpy.ops.mesh.primitive_cone_add(vertices=20,radius1=r1,radius2=r2,depth=v.length,location=(a+b)/2)
    o=bpy.context.object;o.name=name;o.rotation_euler=v.to_track_quat("Z","Y").to_euler()
    return finish(o,m)
def mesh(name,verts,faces,m):
    data=bpy.data.meshes.new(name);data.from_pydata(verts,[],faces);data.update()
    o=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(o);return finish(o,m)
def panel(name,verts,m):
    o=mesh(name,verts,[tuple(range(len(verts)))],m)
    mod=o.modifiers.new("Metal thickness","SOLIDIFY");mod.thickness=.035
    return o
def block(name,pos,size,m,bevel=.035):
    bpy.ops.mesh.primitive_cube_add(size=1,location=pos)
    o=bpy.context.object;o.name=name;o.scale=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bevel:
        mod=o.modifiers.new("Edge detailing","BEVEL");mod.width=bevel;mod.segments=2
        o.modifiers.new("Normals","WEIGHTED_NORMAL")
    return finish(o,m)
def chassis(name,sections,m):
    v=[]
    for y,w,bot,top in sections:
        v.extend([(-w*.8,y,bot),(-w,y,bot+.12),(-w*.92,y,top-.08),(-w*.68,y,top),(w*.68,y,top),(w*.92,y,top-.08),(w,y,bot+.12),(w*.8,y,bot)])
    f=[tuple(reversed(range(8))),tuple(range((len(sections)-1)*8,len(sections)*8))]
    for i in range(len(sections)-1):
        for k in range(8):f.append((i*8+k,i*8+(k+1)%8,(i+1)*8+(k+1)%8,(i+1)*8+k))
    o=mesh(name,v,f,m);mod=o.modifiers.new("Panel bevel","BEVEL");mod.width=.045;mod.segments=2;o.modifiers.new("Normals","WEIGHTED_NORMAL");return o
def export(key):
    bpy.context.view_layer.update()
    objects=[o for o in bpy.context.scene.objects if o.type=="MESH"]
    points=[o.matrix_world@Vector(v) for o in objects for v in o.bound_box]
    lo=Vector(tuple(min(v[i] for v in points) for i in range(3)))
    hi=Vector(tuple(max(v[i] for v in points) for i in range(3)))
    center=Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))
    for o in objects:
        # Apply modifiers before transforming to normalized coordinates.
        bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
        bpy.ops.object.convert(target="MESH")
        mw=o.matrix_world.copy()
        o.data.transform(mw)
        from mathutils import Matrix
        o.matrix_world=Matrix.Identity(4)
        for v in o.data.vertices:
            for i in range(3):v.co[i]=(v.co[i]-center[i])/max(hi[i]-lo[i],.001)
    groups={}
    for o in bpy.context.scene.objects:
        if o.type=="MESH":
            m=o.data.materials[0].name if len(o.data.materials) else ""
            groups.setdefault(m,[]).append(o)
    for group in groups.values():
        if len(group)<2:continue
        bpy.ops.object.select_all(action="DESELECT")
        for o in group:o.select_set(True)
        bpy.context.view_layer.objects.active=group[0]
        bpy.ops.object.join()
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=str(out/("prop_"+key+".glb")),export_format="GLB",use_selection=True)
    print("ORIGINAL_PREVIEW_MODEL",key,flush=True)
black=mat("Graphite body",(.025,.032,.043),.78,.27)
steel=mat("Machined steel",(.18,.22,.27),.85,.3)
rubber=mat("Rubber",(.018,.019,.022),0,.87)
glass=mat("Smoked canopy",(.035,.075,.11),.5,.12)
red=mat("Rear lamps",(.58,.018,.02),.2,.22)
white=mat("Headlights",(.72,.79,.83),.2,.2)
gold=mat("Muted gold",(.54,.37,.09),.65,.4)
# Long, sculpted turbine coupe; original approximation, not a licensed film mesh.
reset()
sections=[(-3.2,.42,.28,.53),(-2.75,.78,.26,.68),(-1.85,1.04,.22,.87),(-.7,1.12,.22,.94),(.5,1.08,.22,.88),(1.6,1.02,.22,.86),(2.65,.85,.25,.72),(3.1,.55,.31,.59)]
verts=[]
for y,w,b,t in sections:
    for x,z in [(-w*.8,b),(-w,b+.16),(-w*.96,t-.12),(-w*.62,t),(w*.62,t),(w*.96,t-.12),(w,b+.16),(w*.8,b)]:verts.append((x,y,z))
faces=[tuple(reversed(range(8))),tuple(range((len(sections)-1)*8,len(sections)*8))]
for i in range(len(sections)-1):
    for k in range(8):faces.append((i*8+k,i*8+(k+1)%8,(i+1)*8+(k+1)%8,(i+1)*8+k))
o=mesh("Sculpted body",verts,faces,black)
be=o.modifiers.new("Rounded bodywork","BEVEL");be.width=.10;be.segments=3
o.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
ell("Canopy",(0,.38,.96),(.69,1.04,.39),glass)
for x in [-1,1]:
    for y in [-1.8,1.75]:
        cyl("Tyre",(x,y,.43),.48,.38,rubber,(0,math.pi/2,0))
        cyl("Wheel rim",(x*1.20,y,.43),.29,.07,steel,(0,math.pi/2,0))
        cyl("Hub",(x*1.25,y,.43),.12,.08,black,(0,math.pi/2,0))
    ell("Wheel housing",(x*.83,-1.7,.76),(.34,.95,.30),black)
    ell("Rear wheel housing",(x*.83,1.78,.77),(.34,1.02,.31),black)
    panel("Swept rear fin",[(x*.93,.65,.82),(x*.95,2.85,.72),(x*.95,3.05,1.7),(x*.95,2.22,1.36)],black)
    ell("Headlamp",(x*.52,-2.79,.58),(.19,.13,.09),white)
    ell("Tail lamp",(x*.48,2.91,.54),(.18,.08,.08),red)
    for k in range(5):ell("Side intake",(x*1.035,-.55+k*.16,.58),(.035,.055,.12),steel)
cyl("Intake rim",(0,-3.15,.59),.34,.14,steel,(math.pi/2,0,0))
cyl("Turbine interior",(0,-3.24,.59),.25,.04,rubber,(math.pi/2,0,0))
cyl("Turbine hub",(0,-3.28,.59),.09,.07,steel,(math.pi/2,0,0))
for i in range(12):
    a=i*math.tau/12
    taper("Intake blade",(.08*math.cos(a),-3.28,.59+.08*math.sin(a)),(.22*math.cos(a+.2),-3.28,.59+.22*math.sin(a+.2)),.022,.025,steel)
cyl("Rear exhaust",(0,3.06,.57),.23,.26,steel,(math.pi/2,0,0))
export("preview_turbine_coupe")
# Original armored mannequins, variations of finish and cape for display only.
for key,colors in [("classic",((.16,.19,.25),(.025,.055,.12))),("1989",((.035,.037,.04),(.014,.017,.024))),("1992",((.065,.07,.08),(.022,.024,.03))),("animated",((.24,.26,.3),(.025,.045,.095))),("begins",((.06,.075,.08),(.028,.03,.036))),("modern",((.13,.14,.15),(.028,.03,.034))),("arkham",((.12,.14,.18),(.035,.045,.062))),("robin",((.29,.035,.043),(.06,.17,.075)))]:
    reset()
    suit=mat("Suit "+key,colors[0],.25,.48);cape=mat("Cape "+key,colors[1],0,.7)
    ell("Torso",(0,0,1.39),(.32,.18,.38),suit)
    ell("Waist",(0,0,1.11),(.22,.15,.22),suit)
    ell("Pelvis",(0,0,.98),(.23,.15,.16),cape)
    ell("Helmet",(0,-.015,1.94),(.145,.145,.20),cape)
    taper("Neck",(0,0,1.65),(0,0,1.81),.115,.10,cape)
    for x in [-1,1]:
        ell("Chest plate",(x*.14,-.125,1.52),(.18,.08,.13),suit)
        ell("Shoulder armor",(x*.34,0,1.57),(.14,.15,.17),suit)
        taper("Upper arm",(x*.34,0,1.52),(x*.40,0,1.26),.11,.087,suit)
        taper("Gauntlet",(x*.40,0,1.27),(x*.43,-.01,1.01),.09,.075,cape)
        ell("Glove",(x*.43,-.01,.96),(.075,.075,.095),cape)
        taper("Thigh",(x*.12,0,.99),(x*.15,0,.53),.14,.095,suit)
        taper("Boot",(x*.15,0,.53),(x*.16,0,.12),.10,.09,cape)
        ell("Foot",(x*.16,-.055,.09),(.11,.18,.09),cape)
        ell("Eye",(x*.054,-.144,1.96),(.034,.009,.012),white)
        if key!="robin":taper("Cowl ear",(x*.105,0,2.06),(x*.13,.015,2.27),.054,.004,cape)
    for z in [1.32,1.22]:
        for x in [-.075,.075]:ell("Abdominal plate",(x,-.15,z),(.075,.045,.047),suit)
    ell("Utility belt",(0,0,1.05),(.25,.17,.063),gold)
    for x in [-.15,-.08,0,.08,.15]:ell("Belt pouch",(x,-.14,1.05),(.038,.045,.05),gold)
    panel("Draped cape",[(-.34,.12,1.67),(.34,.12,1.67),(.51,.25,.25),(.23,.29,.12),(0,.31,.24),(-.25,.29,.12),(-.51,.25,.25)],cape)
    export("preview_suit_"+key)

# Additional original, low-poly comic-inspired display vehicles.
for key,retro in [("preview_retro_roadster",True),("preview_armored_coupe",False)]:
    reset()
    chassis("Coachbuilt hull" if retro else "Armored wedge", [(-2.75,.80,.25,.65),(-1.9,1.08,.22,.82),(-.7,1.0,.23,.78),(.8,1.02,.23,.83),(2.2,1.08,.24,.78),(2.75,.82,.29,.62)] if retro else [(-2.65,.48,.30,.55),(-1.6,1.15,.22,.98),(.1,1.06,.22,1.05),(1.4,1.24,.25,.93),(2.5,.95,.27,.68)],black)
    block("Front grille",(0,-2.61,.53),(1.0,.15,.25),steel)
    for j in range(7):block("Grille slat",(-.42+j*.14,-2.70,.53),(.045,.04,.22),black,.005)
    ell("Cabin",(0,.15,1.03),(.68,.94,.43),glass)
    for x in [-1,1]:
        for y in [-1.72,1.67]:
            cyl("Tire",(x,y,.42),.46,.40 if retro else .55,rubber,(0,math.pi/2,0))
            cyl("Hub",(x*1.28,y,.42),.25,.07,steel,(0,math.pi/2,0))
            ell("Fender",(x*.79,y,.72),(.43,.84,.35),black)
        if retro:
            panel("Tail fin",[(x*.88,.8,.75),(x*.95,2.65,.6),(x*.95,2.75,1.55)],black)
            ell("Red trim",(x*.78,0,.73),(.07,1.5,.04),red)
        else:
            panel("Angled armor",[(x*.65,-2.5,.55),(x*1.25,-1.4,.92),(x*1.22,.25,.79),(x*.67,.9,1.05)],steel)
        ell("Headlamp",(x*.52,-2.38,.65),(.19,.12,.1),white)
    export(key)
# Original aircraft with broad swept wings, canopy and twin engines.
reset()
ell("Fuselage",(0,0,.32),(.55,2.2,.37),black)
ell("Canopy",(0,-.72,.61),(.37,.77,.29),glass)
for x in [-1,1]:
    panel("Swept wing",[(0,-1.95,.32),(x*3.7,-.2,.31),(x*3.1,1.76,.31),(x*1.55,.96,.31),(x*.58,1.85,.33)],black)
    panel("Vertical tail",[(x*.55,.5,.38),(x*.55,2.05,.32),(x*.55,1.76,1.15)],black)
    cyl("Engine",(x*.46,1.7,.32),.21,.85,steel,(math.pi/2,0,0))
    ell("Landing light",(x*1.7,-.75,.29),(.12,.16,.08),white)
export("preview_swept_aircraft")

# Original museum-style theropod trophy, built as a single GLB.
reset()
hide=mat("Weathered dinosaur hide",(.24,.31,.18),0,.85)
belly=mat("Muted underside",(.35,.34,.22),0,.8)
teeth=mat("Ivory teeth",(.81,.76,.58),0,.55)
ell("Torso",(0,.0,2.2),(.68,1.18,.76),hide)
ell("Hip",(0,.65,2.05),(.68,.72,.65),hide)
taper("Neck",(0,-.70,2.35),(0,-1.44,2.87),.51,.37,hide)
ell("Head",(0,-1.73,2.87),(.40,.68,.39),hide)
ell("Jaw",(0,-1.79,2.60),(.31,.57,.13),belly)
for x in [-1,1]:
    ell("Eye",(x*.33,-1.73,3.00),(.075,.065,.065),gold)
    for i in range(7):
        taper("Tooth",(x*.23,-1.45-i*.105,2.75),(x*.23,-1.45-i*.105,2.63),.035,.003,teeth)
    taper("Thigh",(x*.43,.49,2.03),(x*.57,-.03,1.22),.32,.22,hide)
    taper("Shin",(x*.57,-.03,1.22),(x*.62,.43,.44),.19,.13,hide)
    for dx in [-.13,0,.13]:
        taper("Toe",(x*.62,.43,.39),(x*.62+dx,-.11,.17),.09,.036,hide)
    taper("Upper arm",(x*.49,-.70,2.36),(x*.58,-.83,1.92),.13,.10,hide)
    taper("Forearm",(x*.58,-.83,1.92),(x*.57,-1.22,1.98),.10,.055,hide)
tail=[(0,1.0,2.15),(0,2.05,2.02),(0,3.0,1.88),(.13,3.8,1.92),(.3,4.5,2.10)]
for i in range(len(tail)-1):
    taper("Tail segment",tail[i],tail[i+1],.46*(1-i/4),.46*(1-(i+1)/4)+.015,hide)
export("preview_theropod_trophy")

# Distinct original preview vehicles for the animated and modern muscle-car eras.
for key,animated in [("preview_animated_batmobile",True),("preview_muscle_batmobile",False)]:
    reset()
    blue=mat("Midnight blue",(.035,.065,.13),.55,.32)
    paint=blue if animated else black
    length=3.3 if animated else 2.65
    chassis("Long panel body",[(-length,.60,.24,.58),(-length*.72,.95,.22,.75),(-.4,1.04,.23,.83),(.8,1.01,.22,.80),(length*.75,1.04,.23,.74),(length,.72,.27,.62)],paint)
    block("Front splitter",(0,-length*.95,.30),(1.75,.37,.14),black)
    for j in range(6):block("Side vent",(0.98 if j%2 else -.98,-.6+(j//2)*.24,.60),(.05,.13,.19),steel,.008)
    ell("Cabin",(0,1.0 if animated else .24,1.0),(.62,.72 if animated else .98,.36),glass)
    for x in [-1,1]:
        for y in [-length*.62,length*.59]:
            cyl("Tire",(x*.87,y,.42),.44,.39,rubber,(0,math.pi/2,0))
            cyl("Rim",(x*1.08,y,.42),.25,.065,steel,(0,math.pi/2,0))
            ell("Fender",(x*.76,y,.72),(.39,.77,.28),paint)
        ell("Headlamp",(x*.62,-length*.91,.60),(.18,.09,.10),white)
        if animated:
            panel("Tall tapered tail",[(x*.85,.55,.75),(x*.9,length*.92,.68),(x*.88,length*.95,1.45),(x*.77,1.75,1.11)],paint)
        else:
            ell("Side exhaust",(x*.99,.72,.42),(.10,1.0,.10),steel)
            ell("Rear light",(x*.62,length*.88,.62),(.24,.08,.085),red)
    if animated:
        cyl("Central turbine",(0,-length*.97,.57),.23,.14,steel,(math.pi/2,0,0))
    else:
        ell("Exposed engine",(0,1.98,.88),(.49,.47,.29),steel)
        for x in [-.30,.30]:
            for i in range(4):
                cyl("Engine intake",(x,1.65+i*.16,1.12),.085,.19,steel)
    export(key)

# Original Red Hood-inspired helmet display, not an imported franchise model.
reset()
helmet_red=mat("Crimson lacquer",(.52,.018,.025),.58,.24)
ell("Helmet shell",(0,0,.21),(.16,.16,.215),helmet_red)
ell("Chin guard",(0,-.035,.095),(.105,.12,.095),helmet_red)
for x in [-1,1]:
    ell("Dark eye recess",(x*.061,-.142,.255),(.051,.025,.022),black)
    ell("White eye lens",(x*.061,-.165,.255),(.036,.008,.012),white)
export("preview_red_hood_helmet")

# Furnished manor and clinical/industrial props, original meshes.
oak=mat("Dark polished walnut",(.115,.048,.024),.08,.36)
brass=mat("Antique brass",(.47,.29,.09),.65,.35)
paper=mat("Aged paper",(.65,.55,.39),0,.8)
covers=[mat("Book cloth "+str(i),c,0,.7) for i,c in enumerate([(.22,.038,.045),(.035,.12,.08),(.045,.065,.16),(.27,.15,.055),(.12,.055,.033),(.13,.12,.10)])]
reset()
for x in [-.94,.94]:block("Carved upright",(x,0,1.5),(.14,.46,3),oak)
block("Back",(0,.19,1.5),(1.9,.07,3),oak)
for z in [.08,.66,1.24,1.82,2.40,2.95]:
    block("Shelf",(0,0,z),(1.92,.48,.08),oak)
    block("Moulding",(0,-.25,z),(1.96,.07,.07),brass,.012)
for row in range(5):
    x=-.84
    j=0
    while x<.78:
        w=.065+((j*7+row*3)%9)*.009
        h=.31+((j*11+row)%10)*.016
        z=.12+row*.58+h/2
        block("Book spine",(x+w/2,-.045,z),(w,.30,h),covers[(j+row*2)%len(covers)],.006)
        block("Page block",(x+w/2,.025,z),(w*.77,.20,h*.93),paper,.003)
        for k in [-1,1]:block("Gilt spine",(x+w/2,-.198,z+k*h*.27),(w*.85,.005,.012),brass,.001)
        x+=w+.009;j+=1
export("gotham_full_bookshelf")
reset()
for i in range(8):
    a=math.tau*i/8
    taper("Curved arm",(0,0,.7),(.7*math.cos(a),.7*math.sin(a),.2),.035,.035,brass)
    cyl("Candle cup",(.7*math.cos(a),.7*math.sin(a),.24),.11,.07,brass)
    cyl("Candle",(.7*math.cos(a),.7*math.sin(a),.36),.035,.22,paper)
    ell("Flame",(.7*math.cos(a),.7*math.sin(a),.5),(.03,.03,.065),gold)
cyl("Central stem",(0,0,.65),.06,1.3,brass)
export("gotham_chandelier")
reset()
for x in [-.43,.43]:
    for y in [-.85,.85]:
        taper("Bed leg",(x,y,0),(x,y,.54),.035,.035,steel)
block("Frame",(0,0,.55),(1,2,.12),steel);block("Mattress",(0,0,.72),(.91,1.88,.20),paper,.07);block("Pillow",(0,.66,.85),(.65,.38,.13),white,.06)
for x in [-.52,.52]:block("Side safety rail",(x,0,.86),(.055,1.1,.1),steel)
export("gotham_medical_bed")
reset()
block("Display plinth",(0,0,.35),(1,.65,.7),oak);block("Bronze frame",(0,0,.74),(1.03,.68,.07),brass)
for x in [-.48,.48]:
    for y in [-.30,.30]:block("Glass support",(x,y,.98),(.035,.035,.45),brass)
block("Top frame",(0,0,1.22),(1.02,.67,.04),brass);ell("Museum relic",(0,0,.93),(.18,.15,.17),gold)
export("gotham_display_case")
reset()
cyl("Training bag",(0,0,1),.29,1.6,rubber);cyl("Suspension",(0,0,1.9),.035,.35,steel)
for z in [.32,1.68]:cyl("Leather seam",(0,0,z),.295,.04,black)
export("gotham_training_bag")
reset()
chassis("Boat hull",[(-2.8,.15,.18,.55),(-1.6,.85,.08,.66),(0,1.05,.08,.75),(1.8,.98,.12,.68),(2.5,.7,.2,.6)],black)
block("Cockpit",(0,.5,.76),(1.35,1.3,.22),glass,.09)
for x in [-.65,.65]:cyl("Water jet",(x,2.43,.42),.22,.25,steel,(math.pi/2,0,0))
export("gotham_boat")
