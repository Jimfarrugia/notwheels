#!/usr/bin/env python3
"""Download the CC0 art into assets/, the cat into .cat/, the dog into .dog/ and the person into .person/. Safe to re-run: files with the right checksum are skipped."""
import hashlib, json, sys, urllib.request, uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "assets"
MODELS_2K = "sofa_03 mid_century_lounge_chair modern_coffee_table_01 modern_wooden_cabinet wooden_bookshelf_worn Ottoman_01".split()
MODELS_1K = ("side_table_01 book_encyclopedia_set_01 potted_plant_01 potted_plant_02 throw_pillows_01 "
             "fancy_picture_frame_01 ceramic_vase_02 brass_vase_01 "
             "rubber_duck_toy chess_set wicker_basket_01 boombox football carved_wooden_elephant "
             "tea_set_01 modern_ceiling_lamp_01 mantel_clock_01 gamepad "
             # The garage
             "bench_vice_01 old_drill_press metal_toolbox cardboard_box_01 cross_pein_hammer adjustable_wrench combination_wrench "
             "pliers screwdrivers_02 ratchet_wrench measuring_tape_01 Drill_01 hand_plane_no4 handsaw_wood small_oil_can_01 oil_tin "
             "spray_paint_bottles cleaner_tin_01 can_rusted barrel_03 old_tyre metal_tool_chest steel_frame_shelves_01 "
             "metal_jerrycan_green ladder_sectioned_01 plastic_broom hand_truck cement_bag mounted_fluorescent_lights "
             # The back yard
             "wooden_picnic_table plastic_monobloc_chair_01 planter_box_01 planter_box_03 planter_pot_clay potted_plant_04 "
             "garden_hose_wall_mounted_01 garden_sprinkler_01 garden_gnome watering_can_metal_01 trowel_01 compost_bags "
             # The roof
             "modular_metal_gutter baseball_01 fishermans_hat dry_branches_medium_01 "
             # The laundry
             "all_purpose_cleaner bleach_bottle multi_cleaner_5_litre drain_cleaner plunger WetFloorSign_01 plastic_container "
             "plastic_crate_02 wall_clock "
             # The attic
             "treasure_chest GothicCabinet_01 vintage_grandfather_clock_01 vintage_suitcase Rockingchair_01 spinning_wheel_01 "
             "wooden_crate_02 Television_01 filmstrip_projector_8mm fancy_picture_frame_02 ornate_mirror_01 Ukulele_01 mousetrap "
             # The baggage claim
             "security_camera_01 korean_fire_extinguisher_01 "
             # The park
             "painted_wooden_bench metal_trash_can street_lamp_02 wooden_bucket_01 "
             # The server room
             "office_notepads fire_alarm utility_box_01 "
             # The theme park
             "horse_statue_01").split()
TEXTURES_2K = ("herringbone_parquet poly_wool_herringbone "
               "painted_plaster_wall rough_linen "
               "garage_floor concrete_block_wall wooden_garage_door plywood "
               "leafy_grass weathered_plank_siding patio_tiles square_tiles_03 "   # the back yard, and the first two for the roof
               "roof_slates_03 red_brick "
               "floor_tiles_06 "   # the laundry
               "wood_planks old_planks_02 "   # the attic
               "terrazzo_tiles "   # the baggage claim
               "oak_veneer_01 "   # the server room's desk
               "wood_floor").split()   # the recording studio
TEXTURES_1K = ("terry_cloth waffle_pique_cotton gingham_check denim_fabric rough_wood "   # the laundry's washing, and the attic
               "rubber_tiles "   # the baggage claim's belts
               "playground_sand rubberized_track gravel_concrete_03 granular_concrete "   # the park
               "fabric_leather_01 "   # the recording studio's amplifiers
               "red_sand worn_rock_natural_01").split()   # Uluru
HDRIS = {"suburban_garden": "2k", "belfast_sunset_puresky": "2k"}
TOY_CAR = "https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/ToyCar/glTF-Binary/ToyCar.glb"


def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": "asset-browser/1.0"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read()


def save(info, dest):
    dest = dest.resolve()
    if not dest.is_relative_to(ROOT.resolve()):
        sys.exit(f"refusing to write outside assets/: {dest}")
    if dest.exists() and hashlib.md5(dest.read_bytes()).hexdigest() == info["md5"]:
        return
    data = fetch(info["url"])
    if hashlib.md5(data).hexdigest() != info["md5"]:
        sys.exit(f"checksum mismatch: {info['url']}")
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(data)


def files(asset):
    return json.loads(fetch(f"https://api.polyhaven.com/files/{asset}"))


for names, res in ((MODELS_2K, "2k"), (MODELS_1K, "1k")):
    for name in names:
        gltf = files(name)["gltf"][res]["gltf"]
        save(gltf, ROOT / "models" / name / f"{name}.gltf")
        for rel, inc in gltf["include"].items():
            save(inc, ROOT / "models" / name / rel)
        print("model", name)
for names, res in ((TEXTURES_2K, "2k"), (TEXTURES_1K, "1k")):
    for name in names:
        f = files(name)
        for key, short in (("Diffuse", "diff"), ("nor_gl", "nor"), ("arm", "arm")):
            save(f[key][res]["jpg"], ROOT / "textures" / name / f"{name}_{short}.jpg")
        print("texture", name)
for name, res in HDRIS.items():
    save(files(name)["hdri"][res]["hdr"], ROOT / "hdri" / f"{name}.hdr")
    print("hdri", name)
car = ROOT / "models" / "toy_car" / "ToyCar.glb"
if not car.exists():
    car.parent.mkdir(parents=True, exist_ok=True)
    car.write_bytes(fetch(TOY_CAR))
# Both animals are by Paweł Wałasiewicz, https://www.blendkit.com. Royalty-free: fine in a game, but the models mustn't be
# shared, so neither they nor what blender/cat.py and blender/dog.py make of them are in git
# The person is a scan by OverseerThuror, CC0, so what blender/person.py makes of it is in git. Only the original, with its logos, isn't
ANIMALS = {   # what: where it goes, its id there, its checksum, and its size if it isn't 4K
    "Ginger Cat (rigged with IK)": (".cat/ginger_cat_4k.blend", "6d772d59-15f2-4a57-a593-e664765448f1", "9acc833a4b1b46683e24dbe0755e3f26a708b038fc7484637bb2d43d1e895ec1"),
    "German Shepherd": (".dog/german_shepherd_4k.blend", "d45d4039-660e-460d-b6e6-b3c2a4742a6c", "3dcb9ae81ec0f6e6363c8ba55a5403955f8e09df7c4aef3915aa8347fc754268"),
    "Male Hoodie Standing": (".person/male_hoodie_standing_2k.blend", "18c3e1a7-459a-42fb-9a01-e97fb9873f0f", "dea1a45e03c9977e97ffcbb9c2eb70a04d6040d2eecdc17ac181b811773c18fb", "2K"),
}
for name, (where, asset, sha256, *size) in ANIMALS.items():
    dest = ROOT.parent / where
    if not dest.exists() or hashlib.sha256(dest.read_bytes()).hexdigest() != sha256:
        found = json.loads(fetch(f"https://www.blenderkit.com/api/v1/search/?query=asset_base_id:{asset}"))["results"][0]
        link = next(f["downloadUrl"] for f in found["files"] if f["fileType"] == "resolution_" + (size[0] if size else "4K"))
        data = fetch(json.loads(fetch(f"{link}?scene_uuid={uuid.uuid4()}"))["filePath"])
        if hashlib.sha256(data).hexdigest() != sha256:
            sys.exit(f"checksum mismatch: {name}")
        dest.parent.mkdir(exist_ok=True)
        dest.write_bytes(data)
print("done")
