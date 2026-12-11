"""Required CC0 library assets; fail if any core file cannot be downloaded."""
import pathlib, urllib.request, json, concurrent.futures, time
from urllib.parse import urlparse,urljoin,unquote
from PIL import Image
from io import BytesIO
root=pathlib.Path("materials/photo");root.mkdir(parents=True,exist_ok=True)
cache=pathlib.Path("tools/cache");cache.mkdir(parents=True,exist_ok=True)
def get(url,cap=45_000_000):
    if urlparse(url).scheme!="https":raise ValueError("https required")
    req=urllib.request.Request(url,headers={"User-Agent":"3DNA-Reborn open source Android project"})
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req,timeout=35) as r:data=r.read(cap+1)
            if len(data)>cap:raise ValueError("oversized")
            return data
        except Exception:
            if attempt==2:raise
            time.sleep(2**attempt)
def meta(asset):
    return json.loads(get("https://api.polyhaven.com/files/"+asset))
def maps(pair):
    key,asset=pair;m=meta(asset);lookup={k.lower():k for k in m}
    result=[]
    for aliases,suffix in [(("diff","diffuse","albedo"),""),(("nor_gl","normal_gl"),"_normal"),(("rough","roughness"),"_rough")]:
        kind=next(lookup[a] for a in aliases if a in lookup)
        formats=m[kind]["1k"];entry=formats.get("jpg") or formats.get("png") or formats.get("jpeg")
        data=get(entry["url"]);im=Image.open(BytesIO(data)).convert("RGB")
        path=root/(key+suffix+".jpg");im.save(path,quality=92)
        print("VERIFIED_PBR",key,kind,im.size,path.stat().st_size,flush=True)
        result.append(str(path))
    return result
def model(pair):
    key,asset=pair;m=meta(asset)
    entry=m["gltf"]["1k"]["gltf"]
    folder=cache/key;folder.mkdir(parents=True,exist_ok=True)
    gltf=get(entry["url"]);doc=json.loads(gltf);includes=entry.get("include",{})
    for part in doc.get("buffers",[])+doc.get("images",[]):
        uri=part.get("uri","")
        if not uri or uri.startswith("data:"):continue
        dest=(folder/unquote(uri)).resolve()
        if not dest.is_relative_to(folder.resolve()):raise ValueError("unsafe URI")
        dest.parent.mkdir(parents=True,exist_ok=True)
        info=includes.get(uri,{})
        dest.write_bytes(get(info.get("url") or urljoin(entry["url"],uri)))
    (folder/"asset.gltf").write_bytes(gltf)
    print("VERIFIED_MODEL",key,asset,flush=True)
    return asset
with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
    textures=list(pool.map(maps,[("lab_wood","wood_planks"),("lab_stone","rock_wall_02")]))
    assets=list(pool.map(model,[("shelf","wooden_bookshelf_worn"),("books","book_encyclopedia_set_01"),("desk","wooden_table_02"),("chair","dining_chair_02"),("lantern","wooden_lantern_01")]))
for key,asset in [("sofa","sofa_02"),("bed","vintage_day_bed"),("tree","pine_sapling_small")]:
    try:assets.append(model((key,asset)))
    except Exception as e:print("OPTIONAL_WORLD_ASSET",key,str(e),flush=True)

# Optional expansion assets: no paid downloads or authentication.
import zipfile
catalog=json.loads(pathlib.Path("tools/free_asset_catalog.json").read_text())
def ambient_material(pair):
    key,asset=pair
    data=get("https://ambientcg.com/get?file="+asset+"_1K-JPG.zip",cap=25_000_000)
    outputs=[]
    with zipfile.ZipFile(BytesIO(data)) as archive:
        for map_name,suffix in [("Color",""),("NormalGL","_normal"),("Roughness","_rough")]:
            matches=[m for m in archive.infolist() if pathlib.PurePosixPath(m.filename).name.lower().endswith("_"+map_name.lower()+".jpg")]
            if len(matches)!=1 or matches[0].file_size>15_000_000:
                raise ValueError("missing or oversized map: "+map_name)
            im=Image.open(BytesIO(archive.read(matches[0])))
            if max(im.size)>2048:raise ValueError("unexpected texture size")
            path=root/(key+suffix+".jpg")
            im.convert("RGB").save(path,quality=90)
            outputs.append(str(path))
    print("VERIFIED_AMBIENTCG",asset,flush=True)
    return outputs
for key,asset in catalog["polyhaven"].items():
    try:assets.append(model((key,asset)))
    except Exception as e:print("OPTIONAL_EXPANSION_MODEL",key,str(e),flush=True)
for key,asset in catalog["ambientcg"].items():
    try:textures.append(ambient_material((key,asset)))
    except Exception as e:print("OPTIONAL_EXPANSION_TEXTURE",key,str(e),flush=True)

(cache/"manifest.json").write_text(json.dumps({"assets":assets,"textures":textures},indent=2))
