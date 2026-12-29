"""Background Blender export of Banka-07. Keep local mechanical animation only."""
from pathlib import Path
import bpy
from mathutils import Matrix, Vector

scene = bpy.context.scene
scene.frame_set(1)
root = scene.objects['ROOT']
root.animation_data_clear()
root.matrix_world = Matrix.Identity(4)
bpy.context.view_layer.update()
parts = [root, *root.children_recursive]
bpy.ops.object.select_all(action="DESELECT")
for part in parts:
    part.select_set(True)
positions = [part.matrix_world @ Vector(p) for part in parts if part.type == 'MESH' for p in part.bound_box]
print('BOUNDS', [(min(p[i] for p in positions), max(p[i] for p in positions)) for i in range(3)])
print('LENS',scene.objects['Cyclops.006'].matrix_world.translation)
print('TRACK',scene.objects['Track shoe'].matrix_world.translation)
scene.frame_set(13)
print('TRACK12',scene.objects['Track shoe'].matrix_world.translation)
scene.frame_set(1)
out = Path(__file__).resolve().parents[1] / 'assets' / 'banka07.glb'
bpy.ops.export_scene.gltf(filepath=str(out),use_selection=True,export_format='GLB',
    export_animation_mode='SCENE',export_frame_range=True,export_force_sampling=True,
    export_cameras=False,export_lights=False,export_yup=True)

# Blender may split the scene into an action per animated tread. They all
# share a clock. Merge their glTF channels without changing any keyframes.
import json
import struct
blob = out.read_bytes()
end = 20 + struct.unpack_from('<I', blob, 12)[0]
doc = json.loads(blob[20:end])
drive = dict(name='Drive', channels=[], samplers=[])
for clip in doc['animations']:
    offset = len(drive['samplers'])
    for channel in clip['channels']:
        channel['sampler'] += offset
        drive['channels'].append(channel)
    drive['samplers'].extend(clip['samplers'])
doc['animations'] = [drive]
data = json.dumps(doc, separators=(',', ':')).encode()
data += b' ' * (-len(data) % 4)
length = 20 + len(data) + len(blob) - end
out.write_bytes(struct.pack('<4sIII4s', b'glTF', 2, length, len(data), b'JSON') + data + blob[end:])

