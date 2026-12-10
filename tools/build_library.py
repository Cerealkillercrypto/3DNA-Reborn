import bpy, math, random, pathlib
from mathutils import Vector
random.seed(13)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
root=pathlib.Path.cwd()
def mat(name,color,rough=.7,metal=0,tex=None):
    m=bpy.data.materials.new(name);m.use_nodes=True
    n=m.node_tree.nodes; l=m.node_tree.links; p=n.get("Principled BSDF")
    p.inputs["Base Color"].default_value=(*color,1);p.inputs["Roughness"].default_value=rough;p.inputs["Metallic"].default_value=metal
    if tex:
        for suff,socket in [("","Base Color"),("_rough","Roughness"),("_normal","Normal")]:
            path=root/"materials"/"photo"/(tex+suff+".jpg")
            if not path.exists():continue
            image=n.new("ShaderNodeTexImage");image.image=bpy.data.images.load(str(path),check_existing=True)
            if suff: image.image.colorspace_settings.name="Non-Color"
            if suff=="_normal":
                norm=n.new("ShaderNodeNormalMap");norm.inputs["Strength"].default_value=.55;l.new(image.outputs["Color"],norm.inputs["Color"]);l.new(norm.outputs["Normal"],p.inputs[socket])
            else:l.new(image.outputs["Color"],p.inputs[socket])
    return m
wood=mat("Aged timber",(.19,.095,.044),.7,tex="wood")
trim=mat("Dark trim",(.095,.045,.02),.72)
paper=mat("Paper edges",(.54,.44,.28),.92)
brass=mat("Patinated brass",(.45,.27,.09),.42,.65)
leathers=[mat("Leather "+str(i),c,.8) for i,c in enumerate([(.19,.041,.035),(.07,.14,.10),(.10,.09,.16),(.27,.16,.07),(.13,.10,.065),(.045,.065,.09)])]
def cube(name,loc,dim,material,bevel=.012):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name;o.dimensions=dim;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(material)
    if bevel:
        md=o.modifiers.new("Rounded edges","BEVEL");md.width=bevel;md.segments=2
        bpy.ops.object.modifier_apply(modifier=md.name)
        if hasattr(o.data,"use_auto_smooth"): o.data.use_auto_smooth=True
        md=o.modifiers.new("Weighted normals","WEIGHTED_NORMAL");bpy.ops.object.modifier_apply(modifier=md.name)
    return o
def shelf(x):
    for sx in [-1.17,1.17]:cube("Cabinet side",(x+sx,4.45,1.35),(.10,.70,2.7),wood,.025)
    cube("Back panel",(x,4.75,1.35),(2.35,.10,2.7),trim)
    for z in [.12,.65,1.18,1.71,2.24,2.64]:cube("Shelf",(x,4.45,z),(2.35,.70,.075),wood,.017)
    for z in [.06,2.65]:cube("Carved cornice",(x,4.11,z),(2.49,.18,.13),trim,.025)
    for row in range(4):
        xpos=x-1.10
        while xpos<x+1.00:
            w=random.uniform(.065,.14);h=random.uniform(.28,.43);z=.70+row*.53
            if row==3:h=min(h,.30)
            d=random.uniform(.23,.36);leather=random.choice(leathers)
            cube("Book pages",(xpos+w/2,4.19,z+h/2),(w-.014,d,h-.018),paper,.003)
            cube("Leather spine",(xpos+w/2,4.19-d/2,z+h/2),(w,.027,h),leather,.007)
            for s in [-1,1]:cube("Cover",(xpos+w/2+s*(w/2-.004),4.19,z+h/2),(.009,d+.028,h),leather,.002)
            for zz in [.12,.76]:cube("Gilt spine band",(xpos+w/2,4.19-d/2-.015,z+h*zz),(w*.84,.006,.007),brass,.001)
            xpos+=w+.013
# Coordinate convention: Blender +Y becomes Godot -Z.
for x in [-3.35,0,3.35]:shelf(x)
# Detailed desk, drawer faces, pulls, turned-look legs and open volume.
cube("Desktop",(0,.8,.82),(2.3,1.1,.12),wood,.035)
for x in [-.98,.98]:
    for y in [.37,1.23]:cube("Desk leg",(x,y,.39),(.15,.15,.78),trim,.035)
for x in [-.63,0,.63]:
    cube("Drawer",(x,.38,.66),(.58,.12,.19),wood,.018);cube("Brass pull",(x,.30,.66),(.19,.035,.038),brass,.012)
cube("Open book pages left",(-.62,.73,.92),(.29,.38,.035),paper,.008).rotation_euler.y=-.12
cube("Open book pages right",(-.33,.73,.92),(.29,.38,.035),paper,.008).rotation_euler.y=.12
# Imported scanned shelf as an additional independent object if available.
path=root/"tools/cache/shelf/shelf.gltf"
if path.exists():
    try:
        before=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(path)); imported=[o for o in bpy.data.objects if o not in before]
        meshes=[o for o in imported if o.type=="MESH"]
        points=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
        if not points:raise ValueError("empty imported asset")
        lo=Vector(tuple(min(v[i] for v in points) for i in range(3)));hi=Vector(tuple(max(v[i] for v in points) for i in range(3)))
        scale=2.2/max(hi.z-lo.z,.01);parent=bpy.data.objects.new("Poly Haven shelf",None);bpy.context.collection.objects.link(parent)
        for o in imported:
            if o.parent not in imported:
                mw=o.matrix_world.copy();o.parent=parent;o.matrix_world=mw
        center=Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))
        parent.scale=(scale,)*3;parent.location=Vector((-3.9,-1.8,0))-center*scale
        parent.rotation_euler.z=0
        print("Poly Haven shelf imported",flush=True)
    except Exception as e: print("Optional shelf import failed",e,flush=True)
# Export one packed GLB with embedded textures. Join mesh objects per material set for fewer draw calls.
groups={}
for o in list(bpy.context.scene.objects):
    if o.type=="MESH" and o.parent is None: groups.setdefault(tuple(m.name for m in o.data.materials),[]).append(o)
for group in groups.values():
    if len(group)<2:continue
    bpy.ops.object.select_all(action='DESELECT')
    for o in group:o.select_set(True)
    bpy.context.view_layer.objects.active=group[0];bpy.ops.object.join()
out=root/"models";out.mkdir(exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(out/"library_lab.glb"),export_format='GLB',export_apply=True)
print("LIBRARY_GLB", (out/"library_lab.glb").stat().st_size,flush=True)
