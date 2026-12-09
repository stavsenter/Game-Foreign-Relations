# Export the 16 character candidates (8 + their "wrong" twins) from character_candidates_rigged.blend
# to game/assets/models/characters/<name>.glb, one file per figure, each with three animations named
# walk / run / grab (the wrong twin's own wrong_* actions are exported under the same three names).
# Run headless:
#   blender.exe -b art/blender/characters/character_candidates_rigged.blend -P art/blender/characters/export_characters_glb.py
# Does not save the .blend.
import bpy
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "..", "game", "assets", "models", "characters"))
os.makedirs(OUT, exist_ok=True)

BASES = ["npc_1_worker", "npc_2_gray_citizen", "soldier_1_rifle", "soldier_2_guard",
         "cultist_1_smiling", "cultist_2_poster_mask", "slasher_1_host", "slasher_2_sack"]


def set_slot(owner, act):
    if hasattr(owner, "action_slot") and len(getattr(act, "slots", [])):
        try:
            owner.action_slot = act.slots[0]
        except Exception as e:
            print("slot", e)


for base in BASES:
    for wrong in (False, True):
        name = base + ("_wrong" if wrong else "")
        arm = bpy.data.objects.get(name + "_rig")
        mesh = bpy.data.objects.get(name)
        if arm is None or mesh is None:
            print("MISSING", name)
            continue
        loc = arm.location.copy()
        arm.location = (0, 0, 0)
        ad = arm.animation_data or arm.animation_data_create()
        ad.action = None
        for tr in list(ad.nla_tracks):
            ad.nla_tracks.remove(tr)
        for kind in ("walk", "run", "grab"):
            act = bpy.data.actions.get(base + "__" + ("wrong_" if wrong else "") + kind)
            if act is None:
                print("no action", base, kind)
                continue
            tr = ad.nla_tracks.new()
            tr.name = kind
            st = tr.strips.new(kind, int(act.frame_range[0]), act)
            set_slot(st, act)
            tr.mute = False
        for pb in arm.pose.bones:
            pb.rotation_euler = (0, 0, 0)
            pb.location = (0, 0, 0)
        bpy.ops.object.select_all(action="DESELECT")
        arm.select_set(True)
        mesh.select_set(True)
        bpy.context.view_layer.objects.active = arm
        path = os.path.join(OUT, name + ".glb")
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                                  export_animation_mode="NLA_TRACKS", export_force_sampling=True,
                                  export_frame_step=1, export_apply=False, export_yup=True)
        print("EXPORTED", path)
        for tr in list(ad.nla_tracks):
            ad.nla_tracks.remove(tr)
        arm.location = loc
print("DONE")
