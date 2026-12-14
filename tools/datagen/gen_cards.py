import os, sys
root = sys.argv[1]
P='PROJ'
# id, name, desc, rarity, cursed, max, glyph, color(rgb), stats[(n,k,v)], special, specials, classes, requires
C = [
 ("multishot","Multishot","+{v} pocisk(ów) w salwie",1,False,4,"⁂",(0.9,0.8,0.5),[("projectile_count",0,1)],"",[],["ranger","mage"],[]),
 ("piercing","Piercing","Pociski przebijają {v} wrogów",1,False,4,"➹",(0.8,0.9,1.0),[("pierce",0,1)],"",[],["ranger","mage"],[]),
 ("ricochet","Ricochet","Pociski odbijają się {s}×",1,False,5,"↯",(0.7,1.0,0.8),[],"ricochet",[1,2,3,4,5],["ranger","mage"],[]),
 ("splitter","Splitter","Zabójczy pocisk dzieli się na {s} odłamki",2,False,5,"✣",(0.9,0.95,1.0),[],"splitter",[2,2,3,3,4],["ranger","mage"],[]),
 ("fire_enchant","Fire Enchant","{s}% szansy na podpalenie",1,False,5,"🔥",(1.0,0.55,0.15),[],"fire",[25,40,55,70,85],[],[]),
 ("frost_enchant","Frost Enchant","Każde trafienie: +{s} mrozu (100 = zamrożenie)",1,False,5,"❄",(0.4,0.95,1.0),[],"frost",[15,22,30,40,50],[],[]),
 ("storm_enchant","Storm Enchant","{s}% szansy na porażenie, które przeskakuje",1,False,5,"ϟ",(0.65,0.6,1.0),[],"storm",[15,22,30,38,45],[],[]),
 ("venom_coating","Venom Coating","Każde trafienie: +{s} stacków trucizny",0,False,5,"☣",(0.45,0.95,0.3),[],"venom",[1,1,2,2,3],[],[]),
 ("serrated_edge","Serrated Edge","{s}% szansy na krwawienie (rani w ruchu)",0,False,5,"⸙",(0.75,0.1,0.15),[],"serrated",[30,45,60,75,90],[],[]),
 ("hex","Hex","{s}% szansy na klątwę (+15% obrażeń na stack)",1,False,5,"✡",(0.75,0.3,0.95),[],"hex",[20,30,40,50,60],[],[]),
 ("crit_explosion","Crit Explosion","Krytyk wybucha za {s}% obrażeń",2,False,5,"✺",(1.0,0.45,0.2),[],"crit_explosion",[40,60,80,100,130],[],[]),
 ("crit_chain","Crit Chain Lightning","Krytyk: piorun łańcuchowy za {s}%",2,False,5,"⌁",(0.7,0.75,1.0),[],"crit_chain",[35,50,65,80,100],[],[]),
 ("crit_gold","Crit Gold","{s}% szansy na monetę przy krytyku",0,False,5,"◉",(1.0,0.85,0.2),[],"crit_gold",[10,15,20,25,30],[],[]),
 ("corpse_explosion","Corpse Explosion","Zabity wróg wybucha za {s}% swojego HP",2,False,5,"✹",(0.95,0.5,0.3),[],"corpse_explosion",[20,30,40,50,65],[],[]),
 ("bloodthirst","Bloodthirst","Zabójstwo leczy {s} HP",0,False,5,"❦",(0.9,0.2,0.25),[],"bloodthirst",[1,2,3,4,5],[],[]),
 ("ground_slam","Ground Slam","Lądowanie z wysoka uderza za {s}%",1,False,5,"⤓",(0.85,0.7,0.5),[],"ground_slam",[80,120,160,200,260],[],[]),
 ("air_dash","Air Dash","Skok w powietrzu bez zapasu skoków = zryw w bok",1,False,1,"⇶",(0.6,0.9,1.0),[],"air_dash",[1],[],[]),
 ("momentum","Momentum","Bieg ładuje do +{s}% obrażeń następnego ataku",1,False,5,"➠",(0.5,1.0,0.8),[],"momentum",[20,35,50,70,90],[],[]),
 ("dodge","Dodge","{s}% szansy na unik",1,False,5,"⤳",(0.8,0.95,1.0),[],"dodge",[6,10,14,18,22],[],[]),
 ("thorns","Thorns","Trafiony oddajesz {s}% obrażeń",0,False,5,"✥",(0.55,0.8,0.35),[],"thorns",[50,80,110,140,180],[],[]),
 ("second_wind","Second Wind","Raz na run wstajesz z 30% HP",2,False,1,"✧",(1.0,0.9,0.4),[],"second_wind",[1],[],[]),
 ("spirit_wolf","Spirit Wolf","Duchowy wilk gryzie za {s}%",2,False,5,"🐺",(0.6,0.85,1.0),[],"spirit_wolf",[60,80,100,125,150],[],[]),
 ("fairy","Fairy","Wróżka leczy {s} HP co 3 s",1,False,5,"✿",(0.6,1.0,0.6),[],"fairy",[2,3,4,6,8],[],[]),
 ("orbiting_swords","Orbiting Swords","{s} miecz(e) krążą wokół ciebie",2,False,5,"⚚",(0.85,0.9,1.0),[],"orbiting_swords",[1,2,3,4,5],[],[]),
 ("arcane_turret","Arcane Turret","Wieżyczka strzela za {s}% obrażeń",2,False,5,"◈",(0.65,0.4,1.0),[],"arcane_turret",[40,55,70,85,100],[],[]),
 ("greed","Greed","+100% złota, ale wrogowie mają +{s}% HP",2,True,1,"$",(0.7,0.2,0.9),[("gold_gain",1,1.0)],"greed",[30],[],[]),
 ("blood_pact","Blood Pact","×2 obrażeń, ale każdy atak kosztuje {s}% HP",2,True,1,"🩸",(0.7,0.2,0.9),[("damage",2,2.0)],"blood_pact",[2],[],[]),
 ("critical_mass","Critical Mass","+{v} do mnożnika każdego tieru krytyka",3,False,5,"✶",(1.0,0.4,0.6),[("crit_step",0,0.5)],"",[],[],[]),
]
E = [
 ("phoenix_volley","Phoenix Volley","Płonące pociski; zabici wrogowie odradzają się jako feniksy",(1.0,0.5,0.1),[],"phoenix_volley",[1],["ranger","mage"],["fire_enchant","multishot"]),
 ("thunder_judgement","Thunder Judgement","Każdy krytyk przywołuje piorun z nieba za {s}%",(0.7,0.75,1.0),[],"thunder_judgement",[150],[],["eagle_eye","storm_enchant"]),
 ("blade_storm","Blade Storm","Dwa razy więcej mieczy: większe, szybsze, ×2 obrażeń",(0.85,0.9,1.0),[],"blade_storm",[1],[],["orbiting_swords","swift_strikes"]),
 ("shatter","Shatter","Zamrożeni wrogowie zawsze dostają MEGA CRIT",(0.4,0.95,1.0),[],"shatter",[1],[],["frost_enchant","brutality"]),
 ("plague","Plague","Wybuchy zwłok rozsiewają truciznę",(0.45,0.95,0.3),[],"plague",[1],[],["venom_coating","corpse_explosion"]),
 ("bloodlust","Bloodlust","Ataki leczą 1% HP, ×2 kradzież życia, ×1,5 obrażeń",(0.9,0.1,0.2),[("damage",2,1.5)],"bloodlust",[1],[],["vampiric_touch","blood_pact"]),
 ("alpha_pack","Alpha Pack","Wataha 3 duchowych wilków",(0.6,0.85,1.0),[],"alpha_pack",[1],[],["spirit_wolf","soul_harvest"]),
 ("aegis","Aegis of Retribution","Tarcza co pół czasu; blok wyzwala falę 300%",(1.0,0.95,0.6),[],"aegis",[1],[],["divine_shield","thorns"]),
]
def arr(kind, vals):
    if kind=="PackedStringArray": return 'PackedStringArray(%s)' % ", ".join('"%s"'%v for v in vals)
    if kind=="PackedInt32Array": return 'PackedInt32Array(%s)' % ", ".join(str(v) for v in vals)
    return 'PackedFloat32Array(%s)' % ", ".join(repr(float(v)) for v in vals)
def write(cid,name,desc,rar,cursed,mx,glyph,col,stats,special,specials,classes,requires,evo):
    t='''[gd_resource type="Resource" script_class="UpgradeData" format=3]

[ext_resource type="Script" path="res://systems/run/upgrade_data.gd" id="1"]

[resource]
script = ExtResource("1")
id = &"%s"
display_name = "%s"
description = "%s"
rarity = %d
cursed = %s
max_level = %d
glyph = "%s"
color = Color(%s, %s, %s, 1)
classes = %s
is_evolution = %s
requires = %s
stat_names = %s
stat_kinds = %s
stat_values = %s
special = &"%s"
special_values = %s
''' % (cid,name,desc,rar,str(cursed).lower(),mx,glyph,col[0],col[1],col[2],arr("PackedStringArray",classes),str(evo).lower(),arr("PackedStringArray",requires),
       arr("PackedStringArray",[s[0] for s in stats]),arr("PackedInt32Array",[s[1] for s in stats]),arr("f",[s[2] for s in stats]),special,arr("f",specials))
    open(os.path.join(root,'data/upgrades/%s.tres'%cid),'w',encoding='utf-8').write(t)
ids=[]
for c in C:
    write(*c, False); ids.append(c[0])
os.makedirs(os.path.join(root,'data/upgrades/evolutions'),exist_ok=True)
for e in E:
    cid,name,desc,col,stats,special,specials,classes,req = e
    t_root=os.path.join(root,'data/upgrades/evolutions')
    write(cid,name,desc,3,False,1,"✪",col,stats,special,specials,classes,req,True)
    os.replace(os.path.join(root,'data/upgrades/%s.tres'%cid), os.path.join(t_root,'%s.tres'%cid))
# rebuild pool
existing=["sharpened_blade","swift_strikes","eagle_eye","brutality","iron_skin","vampiric_touch","fleet_foot","wide_swing","gold_rush","double_jump","echo","crit_heal","soul_harvest","divine_shield","overcharge","glass_cannon"]
paths=['res://data/upgrades/%s.tres'%i for i in existing+ids]+['res://data/upgrades/evolutions/%s.tres'%e[0] for e in E]
pool_old=open(os.path.join(root,'data/upgrades/upgrade_pool.tres'),encoding='utf-8').read()
tail=pool_old[pool_old.index('[resource]'):]
import re
tail=re.sub(r'cards = .*\n','CARDS\n',tail)
lines=['[gd_resource type="Resource" script_class="UpgradePool" format=3]','','[ext_resource type="Script" path="res://systems/run/upgrade_pool.gd" id="1"]','[ext_resource type="Script" path="res://systems/run/upgrade_data.gd" id="card_script"]']
for n,p in enumerate(paths):
    lines.append('[ext_resource type="Resource" path="%s" id="c%d"]'%(p,n))
cards='cards = Array[ExtResource("card_script")]([%s])' % ", ".join('ExtResource("c%d")'%n for n in range(len(paths)))
out='\n'.join(lines)+'\n\n'+tail.replace('CARDS',cards)
open(os.path.join(root,'data/upgrades/upgrade_pool.tres'),'w',encoding='utf-8').write(out)
print(len(existing)+len(ids), "cards +", len(E), "evolutions")
