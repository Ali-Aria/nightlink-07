"""Run inside the shared Blender using Tern07.blend as the input scene."""
from pathlib import Path
import bpy, json, struct
source=Path(bpy.data.filepath)
glb=source.parents[2]/'game'/'assets'/'Nightlink07'/'Tern07.glb'
root=bpy.data.objects['Tern_07']
parts=[o for o in root.children if o.type=='MESH']
assert len(parts)==11
assert sum(p.name.startswith('Door_') for p in parts)==8
assert not bpy.data.libraries
with glb.open('rb') as f:
    magic,ver,total=struct.unpack('<4sII',f.read(12))
    assert magic==b'glTF' and ver==2 and total==glb.stat().st_size
    size,kind=struct.unpack('<II',f.read(8))
    contents=json.loads(f.read(size))
assert all('uri' not in b for b in contents['buffers'])
locations={n['name']:n.get('translation',[0,0,0]) for n in contents['nodes']}
for o in sorted(parts,key=lambda p:p.name):
    x,y,z=o.location
    assert max(abs(a-b) for a,b in zip((x,z,-y),locations[o.name]))<1e-4
    print(o.name, 'Blender origin',tuple(round(p,4) for p in o.location),'triangles',len(o.data.loop_triangles))
print('PASS   All 11 mesh pivots agree with the self-contained GLB. No linked libraries.')

