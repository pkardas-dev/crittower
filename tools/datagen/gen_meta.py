import sys, os
root=sys.argv[1]
def gd(v):
    if isinstance(v,bool): return 'true' if v else 'false'
    if isinstance(v,int): return str(v)
    if isinstance(v,float): return repr(v)
    if isinstance(v,str): return '"%s"'%v.replace('"','\\"')
    if isinstance(v,list): return '[%s]'%', '.join(gd(x) for x in v)
    if isinstance(v,dict): return '{\n%s\n}'%',\n'.join('"%s": %s'%(k,gd(x)) for k,x in v.items())
    raise Exception(v)
F,P,M,S=0,1,2,3
# ---------------- items
bases=[
 dict(id="sword",slot="weapon",name="Miecz",glyph="⚔",stat="damage",kind=F,value=3.0),
 dict(id="axe",slot="weapon",name="Topór",glyph="⚒",stat="damage",kind=P,value=0.08),
 dict(id="helm",slot="helmet",name="Hełm",glyph="⛑",stat="max_hp",kind=F,value=12.0),
 dict(id="hood",slot="helmet",name="Kaptur",glyph="☗",stat="armor",kind=F,value=6.0),
 dict(id="plate",slot="armor",name="Napierśnik",glyph="⛨",stat="max_hp",kind=F,value=20.0),
 dict(id="robe",slot="armor",name="Szata",glyph="♜",stat="max_hp",kind=P,value=0.08),
 dict(id="boots",slot="boots",name="Buty",glyph="⚲",stat="move_speed",kind=P,value=0.04),
 dict(id="greaves",slot="boots",name="Nagolenniki",glyph="⚳",stat="armor",kind=F,value=8.0),
 dict(id="ring",slot="ring",name="Pierścień",glyph="◯",stat="crit_chance",kind=F,value=0.03),
 dict(id="band",slot="ring",name="Obrączka",glyph="◎",stat="gold_gain",kind=P,value=0.08),
 dict(id="amulet",slot="amulet",name="Amulet",glyph="❖",stat="crit_damage",kind=F,value=0.12),
 dict(id="talisman",slot="amulet",name="Talizman",glyph="✵",stat="attack_speed",kind=P,value=0.05),
]
affixes=[
 dict(id="dmg_pct",stat="damage",kind=P,min=0.04,max=0.08),
 dict(id="as_pct",stat="attack_speed",kind=P,min=0.03,max=0.06),
 dict(id="crit_c",stat="crit_chance",kind=F,min=0.02,max=0.04),
 dict(id="crit_d",stat="crit_damage",kind=F,min=0.08,max=0.15),
 dict(id="hp_flat",stat="max_hp",kind=F,min=8.0,max=16.0),
 dict(id="armor_flat",stat="armor",kind=F,min=4.0,max=8.0),
 dict(id="move_pct",stat="move_speed",kind=P,min=0.02,max=0.05),
 dict(id="leech",stat="lifesteal",kind=F,min=0.005,max=0.01),
 dict(id="area_pct",stat="area",kind=P,min=0.04,max=0.08),
 dict(id="gold_pct",stat="gold_gain",kind=P,min=0.06,max=0.12),
 dict(id="luck_flat",stat="luck",kind=F,min=0.1,max=0.25),
 dict(id="fire_sp",stat="fire",kind=S,min=6.0,max=12.0),
 dict(id="frost_sp",stat="frost",kind=S,min=4.0,max=8.0),
 dict(id="storm_sp",stat="storm",kind=S,min=5.0,max=10.0),
 dict(id="dodge_sp",stat="dodge",kind=S,min=2.0,max=5.0),
 dict(id="thorns_sp",stat="thorns",kind=S,min=20.0,max=40.0),
]
sets=[
 dict(id="dragon",name="Zbroja Smoka",color="#ff8a30",slots=["weapon","helmet","armor","boots"],
      bonus2=[dict(stat="damage",kind=P,value=0.15)],bonus4=[dict(stat="crit_chance",kind=F,value=0.2),dict(stat="fire",kind=S,value=30.0)],
      text2="+15% obrażeń",text4="+20% szansy na krytyka, ataki podpalają (30%)"),
 dict(id="shadow",name="Strój Cienia",color="#b070ff",slots=["helmet","armor","boots","ring"],
      bonus2=[dict(stat="move_speed",kind=P,value=0.1),dict(stat="dodge",kind=S,value=8.0)],bonus4=[dict(stat="attack_speed",kind=P,value=0.3),dict(stat="echo",kind=S,value=20.0)],
      text2="+10% prędkości ruchu, 8% uniku",text4="+30% szybkości ataku, Echo 20%"),
]
uniques=[
 dict(id="echo_blade",name="Ostrze Echa",slot="weapon",base="sword",stat="echo",kind=S,value=25.0,text="Echo: 25% szansy na powtórzenie ataku"),
 dict(id="phoenix_ring",name="Pierścień Feniksa",slot="ring",base="ring",stat="second_wind",kind=S,value=1.0,text="Raz na run wstajesz z 30% HP"),
 dict(id="storm_amulet",name="Amulet Burzy",slot="amulet",base="amulet",stat="storm",kind=S,value=25.0,text="25% szansy na porażenie"),
 dict(id="wind_boots",name="Buty Wiatru",slot="boots",base="boots",stat="double_jump",kind=S,value=1.0,text="Podwójny skok"),
 dict(id="crown_crits",name="Korona Krytyków",slot="helmet",base="helm",stat="crit_step",kind=F,value=0.5,text="+0,5 do mnożnika tierów krytyka"),
 dict(id="dragon_heart",name="Serce Smoka",slot="armor",base="plate",stat="crit_explosion",kind=S,value=60.0,text="Krytyki wybuchają za 60%"),
]
def arr_dicts(lst): return 'Array[Dictionary]([%s])' % ', '.join(gd(d) for d in lst)
cat='''[gd_resource type="Resource" script_class="ItemCatalog" format=3]

[ext_resource type="Script" path="res://systems/meta/item_catalog.gd" id="1"]

[resource]
script = ExtResource("1")
rarity_names = PackedStringArray("Zwykły", "Niepospolity", "Rzadki", "Epicki", "Legendarny", "Mityczny")
rarity_colors = PackedColorArray(0.75, 0.78, 0.82, 1, 0.4, 0.85, 0.4, 1, 0.3, 0.6, 1, 1, 0.7, 0.35, 1, 1, 1, 0.75, 0.15, 1, 1, 0.3, 0.35, 1)
affix_counts = PackedInt32Array(0, 1, 2, 3, 4, 5)
rarity_mults = PackedFloat32Array(1, 1.15, 1.35, 1.6, 1.9, 2.3)
bases = %s
affixes = %s
sets = %s
uniques = %s
''' % (arr_dicts(bases),arr_dicts(affixes),arr_dicts(sets),arr_dicts(uniques))
open(os.path.join(root,'data/meta/items.tres'),'w',encoding='utf-8').write(cat)
# ---------------- talents
trees={
 "global":[("Siła",[("damage",P,0.03),("crit_damage",F,0.06)],("sharpened_blade","Każdy run zaczynasz z kartą Sharpened Blade")),
           ("Wytrwałość",[("max_hp",F,6.0),("armor",F,3.0)],("iron_skin","Każdy run zaczynasz z kartą Iron Skin")),
           ("Fortuna",[("gold_gain",P,0.05),("crit_chance",F,0.01)],("crit_gold","Każdy run zaczynasz z kartą Crit Gold"))],
 "knight":[("Obrońca",[("max_hp",P,0.03),("armor",F,4.0)],("thorns","Każdy run zaczynasz z kartą Thorns")),
           ("Rzeźnik",[("damage",P,0.04),("crit_damage",F,0.08)],("soul_harvest","Każdy run zaczynasz z kartą Soul Harvest")),
           ("Krzyżowiec",[("attack_speed",P,0.03),("lifesteal",F,0.004)],("divine_shield","Każdy run zaczynasz z kartą Divine Shield"))],
 "ranger":[("Snajper",[("crit_chance",F,0.015),("crit_damage",F,0.08)],("piercing","Każdy run zaczynasz z kartą Piercing")),
           ("Myśliwy",[("attack_speed",P,0.03),("move_speed",P,0.02)],("spirit_wolf","Każdy run zaczynasz z kartą Spirit Wolf")),
           ("Burzowy",[("damage",P,0.04),("area",P,0.03)],("storm_enchant","Każdy run zaczynasz z kartą Storm Enchant"))],
 "mage":[("Piromanta",[("damage",P,0.04),("area",P,0.04)],("fire_enchant","Każdy run zaczynasz z kartą Fire Enchant")),
         ("Kriomanta",[("max_hp",F,6.0),("armor",F,3.0)],("frost_enchant","Każdy run zaczynasz z kartą Frost Enchant")),
         ("Arkanista",[("attack_speed",P,0.03),("crit_chance",F,0.015)],("arcane_turret","Każdy run zaczynasz z kartą Arcane Turret"))],
}
talents=[]; branch_names={}
for tree,branches in trees.items():
    branch_names[tree]=[b[0] for b in branches]
    for bi,(bname,pair,key) in enumerate(branches):
        for tier in range(9):
            if tier==8:
                talents.append(dict(id="%s_%d_key"%(tree,bi),tree=tree,branch=bi,tier=tier,name=bname+": mistrz",max_rank=1,cost=25,stat="",kind=0,value=0.0,grant_card=key[0],desc=key[1]))
            else:
                stat,kind,val=pair[tier%2]
                talents.append(dict(id="%s_%d_%d"%(tree,bi,tier),tree=tree,branch=bi,tier=tier,name="%s %d"%(bname,tier+1),max_rank=3,cost=1+tier//2,stat=stat,kind=kind,value=val,grant_card="",desc=""))
bn='Dictionary[String, PackedStringArray]({%s})' % ', '.join('"%s": PackedStringArray(%s)'%(k,', '.join('"%s"'%x for x in v)) for k,v in branch_names.items())
tt='''[gd_resource type="Resource" script_class="TalentTree" format=3]

[ext_resource type="Script" path="res://systems/meta/talent_tree.gd" id="1"]

[resource]
script = ExtResource("1")
branch_names = %s
talents = %s
''' % (bn, arr_dicts(talents))
open(os.path.join(root,'data/meta/talents.tres'),'w',encoding='utf-8').write(tt)
print(len(talents),"talents")
