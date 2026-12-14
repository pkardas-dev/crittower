"""Copies the chosen CC0 sounds into assets/audio and writes data/audio/sound_bank.tres.

Usage: python tools/datagen/gen_audio.py <project dir> <folder with the extracted packs>
Every sound id lists its variants (one is picked at random) and optional layers
(other ids played at the same time). Ids missing here fall back to the
generated sfxr-style sounds in SfxSynth.
"""
import os, shutil, sys

root, src = sys.argv[1], sys.argv[2]
RPG80 = "80-CC0-RPG-SFX_0"
SFX100 = "100-CC0-SFX_0"
BFH = "sfx_breaking_and_falling"
KRPG = "RPGsounds_Kenney"
KUI = "kenney_interfaceSounds"
KJ = "jingleSounds_Kenney"

# id: (variants [(pack, file)], volume_db, layers)
SOUNDS = {
    "swing": ([(RPG80, "blade_01.ogg"), (RPG80, "blade_02.ogg"), (RPG80, "blade_03.ogg")], -4.0, []),
    "hit": ([(BFH, "bfh1_hit_01.ogg"), (BFH, "bfh1_hit_02.ogg"), (BFH, "bfh1_hit_03.ogg"), (SFX100, "hit_01.ogg"), (SFX100, "hit_02.ogg")], -2.0, []),
    "crit_ring": ([(BFH, "bfh1_metal_hit_01.ogg"), (BFH, "bfh1_metal_hit_02.ogg"), (BFH, "bfh1_metal_hit_03.ogg")], -3.0, []),
    "crit": ([(SFX100, "slam_01.ogg"), (SFX100, "slam_02.ogg"), (SFX100, "slam_03.ogg")], 0.0, ["crit_ring"]),
    "mega_bell": ([(SFX100, "bell_01.ogg"), (SFX100, "bell_02.ogg")], -4.0, []),
    "mega": ([(SFX100, "slam_04.ogg"), (SFX100, "slam_05.ogg")], 1.0, ["crit_ring", "mega_bell"]),
    "ultra_gong": ([(SFX100, "gong_01.ogg")], -3.0, []),
    "ultra": ([(BFH, "bfh1_rock_breaking_01.ogg"), (BFH, "bfh1_rock_breaking_02.ogg")], 2.0, ["crit_ring", "ultra_gong"]),
    "godlike_gong": ([(SFX100, "gong_02.ogg")], 0.0, []),
    "godlike": ([(SFX100, "explosion.ogg")], 3.0, ["godlike_gong", "ultra"]),
    "overkill": ([(BFH, "bfh1_rock_breaking_03.ogg")], 0.0, []),
    "coin": ([(RPG80, "item_coins_01.ogg"), (RPG80, "item_coins_02.ogg"), (RPG80, "item_coins_03.ogg"), (RPG80, "item_coins_04.ogg")], -6.0, []),
    "jump": ([(KRPG, "cloth1.ogg"), (KRPG, "cloth2.ogg"), (KRPG, "cloth3.ogg")], -4.0, []),
    "hurt": ([(BFH, "bfh1_metal_hit_04.ogg"), (BFH, "bfh1_metal_hit_05.ogg"), (BFH, "bfh1_metal_hit_06.ogg")], 0.0, []),
    "enemy_die": ([(RPG80, "creature_misc_01.ogg"), (RPG80, "creature_misc_02.ogg"), (RPG80, "creature_misc_03.ogg"), (RPG80, "creature_misc_04.ogg"), (RPG80, "creature_die_01.ogg")], -3.0, []),
    "shoot": ([(KRPG, "knifeSlice.ogg"), (KRPG, "knifeSlice2.ogg")], -3.0, []),
    "shoot_orb": ([(RPG80, "spell_fire_01.ogg"), (RPG80, "spell_fire_02.ogg"), (RPG80, "spell_fire_03.ogg")], -5.0, []),
    "boom": ([(SFX100, "explosion.ogg")], 0.0, []),
    "roar": ([(RPG80, "creature_roar_01.ogg"), (RPG80, "creature_roar_02.ogg"), (RPG80, "creature_roar_03.ogg")], 2.0, []),
    "card_flip": ([(KRPG, "bookFlip1.ogg"), (KRPG, "bookFlip2.ogg"), (KRPG, "bookFlip3.ogg")], -2.0, []),
    "pick": ([(KUI, "confirmation_001.ogg"), (KUI, "confirmation_002.ogg")], -2.0, []),
    "legendary": ([(KJ, "jingles_STEEL04.ogg")], -2.0, []),
    "portal": ([(RPG80, "spell_01.ogg"), (RPG80, "spell_02.ogg")], -2.0, []),
    "victory": ([(KJ, "jingles_NES09.ogg")], -2.0, []),
    "defeat": ([(KJ, "jingles_NES14.ogg")], -2.0, []),
    "click": ([(KUI, "click_001.ogg"), (KUI, "click_002.ogg")], -6.0, []),
}
MUSIC = {
    "goblin_caves": ("cave_in_game.ogg", -8.0),
    "boss": ("battleThemeA.mp3", -9.0),
}


def find(pack, name):
    for dirpath, _, files in os.walk(os.path.join(src, pack)):
        if name in files:
            return os.path.join(dirpath, name)
    raise SystemExit("missing %s/%s" % (pack, name))


sfx_dir = os.path.join(root, "assets/audio/sfx")
music_dir = os.path.join(root, "assets/audio/music")
os.makedirs(sfx_dir, exist_ok=True)
os.makedirs(music_dir, exist_ok=True)
entries = []
for sid, (variants, vol, layers) in SOUNDS.items():
    paths = []
    for i, (pack, name) in enumerate(variants):
        out = "%s_%d%s" % (sid, i + 1, os.path.splitext(name)[1])
        shutil.copyfile(find(pack, name), os.path.join(sfx_dir, out))
        paths.append('"res://assets/audio/sfx/%s"' % out)
    entries.append('"%s": {"files": [%s], "volume_db": %s, "layers": [%s]}' % (
        sid, ", ".join(paths), repr(vol), ", ".join('"%s"' % l for l in layers)))
music = []
for mid, (name, vol) in MUSIC.items():
    ext = os.path.splitext(name)[1]
    out = "%s%s" % (mid, ext)
    shutil.copyfile(os.path.join(src, name), os.path.join(music_dir, out))
    music.append('"%s": {"file": "res://assets/audio/music/%s", "volume_db": %s}' % (mid, out, repr(vol)))
os.makedirs(os.path.join(root, "data/audio"), exist_ok=True)
with open(os.path.join(root, "data/audio/sound_bank.tres"), "w", encoding="utf-8") as f:
    f.write('[gd_resource type="Resource" script_class="SoundBank" format=3]\n\n'
            '[ext_resource type="Script" path="res://systems/audio/sound_bank.gd" id="1"]\n\n'
            '[resource]\nscript = ExtResource("1")\n'
            'sounds = {\n%s\n}\nmusic = {\n%s\n}\n' % (",\n".join(entries), ",\n".join(music)))
print(len(entries), "sounds,", len(music), "music tracks")
