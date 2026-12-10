# Download optional CC0 assets; all data is kept inside the build runner.
import pathlib, urllib.request, json, concurrent.futures
from urllib.parse import urlparse
root=pathlib.Path("materials/photo"); root.mkdir(parents=True,exist_ok=True)
def get(url,cap=20_000_000):
    if urlparse(url).scheme!="https": raise ValueError("https required")
    req=urllib.request.Request(url,headers={"User-Agent":"3DNA-Reborn open source project"})
    with urllib.request.urlopen(req,timeout=22) as r: data=r.read(cap+1)
    if len(data)>cap: raise ValueError("oversized")
    return data
def maps(pair):
    key,asset=pair
    try:
        meta=json.loads(get("https://api.polyhaven.com/files/"+asset))
        print("Available maps",asset,list(meta),flush=True)
        for aliases,suffix in [(("diff","diffuse","albedo","base_color","basecolor","color"),""),(("nor_gl","normal_gl"),"_normal"),(("rough","roughness"),"_rough")]:
            kind=next((k for k in aliases if k in meta),aliases[0])
            try:
                formats=meta[kind]["1k"]
                entry=formats.get("jpg") or formats.get("jpeg")
                if not entry: raise ValueError("No JPEG format")
                data=get(entry["url"],5_000_000)
                if data[:2]!=b"\xff\xd8": raise ValueError("not JPEG")
                (root/(key+suffix+".jpg")).write_bytes(data)
                print("PBR",key,kind,len(data),flush=True)
            except Exception as e: print("Map unavailable",asset,kind,e,flush=True)
    except Exception as e: print("Asset unavailable",asset,e,flush=True)
with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
    list(pool.map(maps,[("wood","wood_planks"),("beam","wood_planks"),("chapel_stone","rock_wall_02")]))
# Download the shelf glTF and its referenced files; import via Blender below.
try:
    meta=json.loads(get("https://api.polyhaven.com/files/wooden_bookshelf_worn"))
    entry=meta["gltf"]["1k"]["gltf"]
    folder=pathlib.Path("tools/cache/shelf");folder.mkdir(parents=True,exist_ok=True)
    gltf=get(entry["url"]); doc=json.loads(gltf)
    (folder/"shelf.gltf").write_bytes(gltf)
    includes=entry.get("include",{})
    from urllib.parse import urljoin,unquote
    for part in doc.get("buffers",[])+doc.get("images",[]):
        uri=part.get("uri","")
        if not uri or uri.startswith("data:"): continue
        dest=(folder/unquote(uri)).resolve()
        if not dest.is_relative_to(folder.resolve()): raise ValueError("unsafe URI")
        dest.parent.mkdir(parents=True,exist_ok=True)
        info=includes.get(uri,{})
        dest.write_bytes(get(info.get("url") or urljoin(entry["url"],uri)))
    print("CC0 shelf downloaded",flush=True)
except Exception as e:
    print("Shelf unavailable; use original Blender shelf",e,flush=True)
    p=pathlib.Path("tools/cache/shelf/shelf.gltf")
    if p.exists(): p.unlink()
