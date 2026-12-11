"""Import and arrange professional CC0 props in a mobile-sized library."""
import bpy, pathlib, math, json
from mathutils import Vector, Matrix
root=pathlib.Path.cwd()
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
templates={}
def load_asset(key):
    before=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(root/"tools/cache"/key/"asset.gltf"))
    bpy.context.view_layer.update()
    objs=[o for o in bpy.data.objects if o not in before]
    meshes=[o for o in objs if o.type=="MESH"]
    if not meshes:raise ValueError("no mesh: "+key)
    # Copy each imported mesh in world coordinates before removing imported hierarchy.
    parts=[(o.data.copy(),o.matrix_world.copy()) for o in meshes]
    points=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
    lo=Vector(tuple(min(v[i] for v in points) for i in range(3)))
    hi=Vector(tuple(max(v[i] for v in points) for i in range(3)))
    for o in objs:bpy.data.objects.remove(o,do_unlink=True)
    templates[key]=(parts,lo,hi)
    print("MODEL_BOUNDS",key,list(lo),list(hi),flush=True)
for k in ["shelf","books","desk","chair","lantern"]:load_asset(k)
collisions=[]
def place(key,name,x,y,z,height,max_width=100,max_depth=100,angle=0,solid=False):
    parts,lo,hi=templates[key];dim=hi-lo
    s=min(height/max(dim.z,.001),max_width/max(dim.x,.001),max_depth/max(dim.y,.001))
    center=Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))
    transform=Matrix.Translation(Vector((x,y,z)))@Matrix.Rotation(angle,4,"Z")@Matrix.Scale(s,4)@Matrix.Translation(-center)
    for i,(mesh,mw) in enumerate(parts):
        o=bpy.data.objects.new(name+"_"+str(i),mesh);bpy.context.collection.objects.link(o);o.matrix_world=transform@mw
    size=dim*s
    if solid:
        sx=abs(math.cos(angle))*size.x+abs(math.sin(angle))*size.y
        sy=abs(math.sin(angle))*size.x+abs(math.cos(angle))*size.y
        collisions.append({"position":[x,z+size.z/2,-y],"size":[sx,size.z,sy],"visible":False})
    return size
# Determine the upper face of each actual shelf from its mesh, not from made-up geometry.
def shelf_levels():
    parts,lo,hi=templates["shelf"];dim=hi-lo
    areas={}
    for mesh,mw in parts:
        for poly in mesh.polygons:
            n=(mw.to_3x3().inverted().transposed()@poly.normal).normalized()
            if n.z<.92:continue
            p=mw@poly.center
            z=(p.z-lo.z)/dim.z
            if .02<z<.92:
                k=round(z/.018)*.018
                areas[k]=areas.get(k,0)+poly.area
    levels=[]
    for k in sorted(areas,key=areas.get,reverse=True):
        if all(abs(k-v)>.09 for v in levels):
            levels.append(k)
        if len(levels)==5:break
    print("SHELF_LEVELS",sorted(levels),flush=True)
    return sorted(levels) if len(levels)>=3 else [.07,.26,.45,.64,.83]
levels=shelf_levels()
for i,x in enumerate([-3.0,-1.0,1.0,3.0]):
    size=place("shelf","Scaffale_"+str(i),x,4.2,0,2.4,max_width=1.85,max_depth=.95,solid=True)
    for row,h in enumerate(levels):
        next_h=levels[row+1] if row+1<len(levels) else 1.0
        clearance=(next_h-h)*size.z-.04
        if clearance<.12:continue
        # The encyclopedia is an actual textured set, instanced without duplicating textures.
        place("books","Enciclopedia_"+str(i)+"_"+str(row),x,4.2-.04,h*size.z+.015,min(.32,clearance),max_width=size.x*.80,max_depth=size.y*.72)
# preserve the approved shelf as a separate unit near the left wall.
place("shelf","Scaffale_approvato",-4.0,-1.8,0,2.2,max_width=1.8,max_depth=.9,angle=math.pi/2,solid=True)
desk=place("desk","Tavolo",0,.8,0,.79,max_width=2.3,max_depth=1.15,solid=True)
place("chair","Sedia",0,-.55,0,1.0,max_width=.75,max_depth=.75,angle=math.pi,solid=True)
place("lantern","Lanterna_sinistra",-3.0,3.5,2.40,.32,max_width=.24)
place("lantern","Lanterna_destra",3.0,3.5,2.40,.32,max_width=.24)
place("lantern","Lanterna_tavolo",.65,.8,desk.z,.32,max_width=.22)
# Keep materials and linked mesh instances intact.
out=root/"models";out.mkdir(exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(out/"library_lab.glb"),export_format="GLB",export_apply=False)
# Update the room collision data to match the imported furniture.
world=root/"worlds/library_lab.json"
doc=json.loads(world.read_text())
doc["boxes"]=[b for b in doc["boxes"] if b.get("visible",True)]
doc["boxes"].extend(collisions)
world.write_text(json.dumps(doc,indent=2))
print("LIBRARY_GLB",(out/"library_lab.glb").stat().st_size,"COLLIDERS",len(collisions),flush=True)

# Reusable furniture library for Villa Colonna and Eremo.
def export_prop(key):
    if key not in templates:return
    bpy.ops.object.select_all(action="DESELECT")
    parts,lo,hi=templates[key]
    dim=hi-lo
    center=Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))
    transform=Matrix.Diagonal((1/max(dim.x,.001),1/max(dim.y,.001),1/max(dim.z,.001),1))@Matrix.Translation(-center)
    created=[]
    for i,(mesh,mw) in enumerate(parts):
        o=bpy.data.objects.new(key+"_prop_"+str(i),mesh.copy())
        bpy.context.collection.objects.link(o)
        # Bake normalization into vertices, preserve UVs/materials.
        o.data.transform(transform@mw)
        o.select_set(True);created.append(o)
    bpy.context.view_layer.objects.active=created[0]
    bpy.ops.export_scene.gltf(filepath=str(out/("prop_"+key+".glb")),export_format="GLB",use_selection=True)
    for o in created:bpy.data.objects.remove(o,do_unlink=True)
extra_keys=list(json.loads((root/"tools/free_asset_catalog.json").read_text())["polyhaven"])
for k in ["shelf","books","desk","chair","lantern","sofa","bed","tree"]+extra_keys:
    if k not in templates:
        p=root/"tools/cache"/k/"asset.gltf"
        if p.exists():
            try:load_asset(k)
            except Exception as e:
                print("OPTIONAL_PROP_IMPORT",k,str(e),flush=True)
                continue
    if k in templates:
        if k=="tree":
            # Limit mobile mesh complexity before export.
            parts,lo,hi=templates[k]
            reduced=[]
            for mesh,mw in parts:
                o=bpy.data.objects.new("tree_reduce",mesh);bpy.context.collection.objects.link(o)
                bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
                if len(mesh.polygons)>1600:
                    md=o.modifiers.new("Mobile decimate","DECIMATE");md.ratio=1600/len(mesh.polygons)
                    bpy.ops.object.modifier_apply(modifier=md.name)
                reduced.append((o.data.copy(),mw));bpy.data.objects.remove(o,do_unlink=True)
            templates[k]=(reduced,lo,hi)
        try:
            export_prop(k)
        except Exception as e:
            if k in ["shelf","books","desk","chair","lantern"]:raise
            print("OPTIONAL_PROP_EXPORT",k,str(e),flush=True)
            (out/("prop_"+k+".glb")).unlink(missing_ok=True)

# Original low-poly irregular cavern module, using CC0 stone photographs.
# The shared mesh is instanced by Earth-80 instead of baking each rock into a world.
import random
rng=random.Random(1989)
bpy.ops.object.select_all(action="DESELECT")
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3,radius=1)
rock=bpy.context.object
rock.name="CavernRock"
for v in rock.data.vertices:
    p=v.co
    factor=1+0.18*math.sin(p.x*7+p.y*5)*math.cos(p.z*6)+rng.uniform(-0.09,0.09)
    p*=factor
lo=Vector(tuple(min(v.co[i] for v in rock.data.vertices) for i in range(3)))
hi=Vector(tuple(max(v.co[i] for v in rock.data.vertices) for i in range(3)))
for v in rock.data.vertices:
    v.co.x=(v.co.x-(lo.x+hi.x)/2)/max(hi.x-lo.x,.001)
    v.co.y=(v.co.y-(lo.y+hi.y)/2)/max(hi.y-lo.y,.001)
    v.co.z=(v.co.z-lo.z)/max(hi.z-lo.z,.001)
    # Godot uses Y up; Blender glTF export performs the axis conversion.
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project()
bpy.ops.object.mode_set(mode="OBJECT")
mat=bpy.data.materials.new("Cavern stone")
mat.use_nodes=True
bsdf=mat.node_tree.nodes.get("Principled BSDF")
bsdf.inputs["Base Color"].default_value=(.24,.25,.28,1)
bsdf.inputs["Roughness"].default_value=.88
photo=root/"materials/photo/lab_stone.jpg"
if photo.exists():
    tex=mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image=bpy.data.images.load(str(photo),check_existing=True)
    mat.node_tree.links.new(tex.outputs["Color"],bsdf.inputs["Base Color"])
rock.data.materials.append(mat)
bpy.ops.export_scene.gltf(filepath=str(out/"prop_cavern_rock.glb"),export_format="GLB",use_selection=True)
