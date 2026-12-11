"""Fetch public CC0 GLBs directly. No credentials; preserve the original GLB."""
import pathlib, urllib.request, struct, json
root=pathlib.Path("models")
root.mkdir(exist_ok=True)
assets={
 "gotham_trex":"https://cdn.mint.gg/owned-artifacts/465ba3ad45a0c6a3a4b64be1d63169fcf169a03f0d50b9a3528f30566155a364",
 "gotham_clock":"https://mint.gg/examples/library-imports/vintage-grandfather-clock.glb",
 "gotham_chair":"https://mint.gg/examples/library-imports/gothic-wooden-chair.glb",
}
for key,url in assets.items():
 try:
  req=urllib.request.Request(url,headers={"User-Agent":"3DNA-Gotham-Legacy/0.22"})
  with urllib.request.urlopen(req,timeout=45) as r: data=r.read(30*1024*1024+1)
  if len(data)<20 or len(data)>30*1024*1024 or data[:4]!=b"glTF" or struct.unpack_from("<I",data,8)[0]!=len(data): raise ValueError("invalid GLB")
  n=struct.unpack_from("<I",data,12)[0]
  meta=json.loads(data[20:20+n])
  if not meta.get("meshes"): raise ValueError("missing meshes")
  if set(meta.get("extensionsRequired",[])) & {"EXT_meshopt_compression","KHR_mesh_quantization","KHR_draco_mesh_compression"}: raise ValueError("unsupported required compression or quantization")
  for item in meta.get("buffers",[])+meta.get("images",[]):
   if "uri" in item and not item["uri"].startswith("data:"): raise ValueError("external dependency")
  (root/("prop_"+key+".glb")).write_bytes(data)
  print("GOTHAM_CC0_OK",key,len(data))
 except Exception as e:
  print("GOTHAM_CC0_FALLBACK",key,str(e))
