"""Run in Blender with the supplied FPS_Hands_PSX.blend open, in background.
Only the GLB is written. The source file stays intact.
"""
from pathlib import Path
import bpy
import bmesh
from mathutils import Matrix

scene = bpy.context.scene
rigs = [o for o in scene.objects if o.type == 'ARMATURE']
meshes = [o for o in scene.objects if o.type == 'MESH' and o.parent in rigs]
assert len(rigs) == 2
for rig in rigs:
    rig.animation_data_clear()
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)
    rig.data.pose_position = 'REST'
bpy.context.view_layer.update()
for obj in meshes:
    if obj.name.startswith('Arm'):
        fore = obj.parent.data.bones['Fore' + obj.name[-2:]]
        axis = (fore.tail_local - fore.head_local).normalized()
        # The folded cuff covers this edge. Omit the hidden arm under the fabric.
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        hidden = [v for v in bm.verts if (v.co - fore.tail_local).dot(axis) < -.078]
        bmesh.ops.delete(bm, geom=hidden, context='VERTS')
        # Ease skin under the cuff and pin the hidden seam to the forearm.
        weights = bm.verts.layers.deform.active
        group = obj.vertex_groups[fore.name].index
        for v in bm.verts:
            offset = v.co - fore.tail_local
            distance = offset.dot(axis)
            if distance >= -.008:
                continue
            radial = offset - axis * distance
            v.co -= radial * min(.31, (-distance-.008) * 9)
            if distance < -.029:
                v[weights].clear()
                v[weights][group] = 1.
        bm.to_mesh(obj.data)
        bm.free()
        obj.data.update()
    obj.parent = None
    obj.modifiers.clear()
bpy.ops.object.select_all(action='DESELECT')
for rig in rigs:
    rig.select_set(True)
rig = rigs[0]
bpy.context.view_layer.objects.active = rig
bpy.ops.object.join()
rig.name = 'FieldRig'
bpy.ops.object.mode_set(mode='EDIT')
bones = rig.data.edit_bones
root = bones.new('Root')
root.tail = (0,0,.1)
for side in ['.L','.R']:
    upper, fore = bones['Upper'+side], bones['Fore'+side]
    upper.parent = root
    fore.head = fore.tail - fore.vector.normalized() * .274
    delta = upper.vector.normalized() * .306
    upper.tail = fore.head
    upper.head = upper.tail - delta
    for finger in ['Index','Middle','Ring','Little','Thumb']:
        last = bones[finger+'.3'+side]
        end = bones.new(last.name+'_end')
        end.parent = last
        end.head = last.tail
        end.tail = last.tail + last.vector.normalized() * .005
bpy.ops.object.mode_set(mode='OBJECT')
rig.data.pose_position = 'POSE'
for obj in meshes:
    obj.parent = rig
    obj.modifiers.new('Skin', 'ARMATURE').object = rig
    obj.select_set(True)
    print('Exporting', obj.name, len(obj.data.vertices))
out = Path(__file__).resolve().parents[1] / 'assets' / 'fps_hands_psx.glb'
bpy.ops.export_scene.gltf(filepath=str(out), use_selection=True, export_format='GLB',
                          export_animations=False, export_skins=True, export_yup=True)

