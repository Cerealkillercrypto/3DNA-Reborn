import json,pathlib
root=pathlib.Path.cwd()
p=root/"worlds/colonna.json"
doc=json.loads(p.read_text())
backup=json.loads((root/"tools/world_furniture_fallback.json").read_text())
for model in ["sofa","bed"]:
    if not (root/"models"/("prop_"+model+".glb")).exists():
        missing=[b for b in doc["boxes"] if b.get("model")==model]
        doc["boxes"]=[b for b in doc["boxes"] if b.get("model")!=model]
        for b in backup:
            if any(abs(b["position"][0]-p["position"][0])<1.6 and abs(b["position"][1]-p["position"][1])<1.1 and abs(b["position"][2]-p["position"][2])<1.6 for p in missing):doc["boxes"].append(b)
        print("FALLBACK_WORLD_FURNITURE",model,len(missing),flush=True)
p.write_text(json.dumps(doc))
