import json, pathlib, urllib.request, concurrent.futures
root=pathlib.Path("materials/photo"); root.mkdir(parents=True,exist_ok=True)
assets={"wood":"wood_planks","beam":"medieval_wood","chapel_stone":"stone_wall","rockface":"rocky_terrain_02","meadow":"sparse_grass","concrete":"concrete_floor_01","snow":"snow_02"}
def fetch(item):
    key,asset=item
    try:
        req=urllib.request.Request("https://api.polyhaven.com/files/"+asset,headers={"User-Agent":"3DNA-Reborn open source Android project"})
        with urllib.request.urlopen(req,timeout=18) as res: meta=json.load(res)
        entry=meta["diff"]["1k"]["jpg"]
        req=urllib.request.Request(entry["url"],headers={"User-Agent":"3DNA-Reborn open source Android project"})
        with urllib.request.urlopen(req,timeout=25) as res: data=res.read(5_000_001)
        if len(data)>5_000_000 or not data.startswith(b"\xff\xd8"): raise ValueError("invalid JPEG")
        (root/(key+".jpg")).write_bytes(data)
        print("CC0 texture:",key,asset,len(data),flush=True)
    except Exception as e: print("Optional texture unavailable:",asset,str(e),flush=True)
with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool: list(pool.map(fetch,assets.items()))
