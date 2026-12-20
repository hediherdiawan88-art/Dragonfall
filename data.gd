extends RefCounted
const HEROES = [
 ["Vanguard","knight.glb","Greatsword", "Steel Tempest", "Iron Guard"],
 ["Windhunter","rogue.glb","Bow","Storm Volley","Windstep"],
 ["Arcanist","player.glb","Staff","Arcane Nova","Mana Well"],
 ["Nightblade","hooded.glb","Dagger","Shadow Rift","Venom Edge"],
 ["Soulweaver","player.glb","Grimoire","Spirit Legion","Soul Bond"],
 ["Dawnguard","barbarian.glb","Warhammer","Sunburst","Radiant Heart"]
]
# name, damage, reach, attack delay, allowed class (-1 common), element, price
const WEAPONS = [
 ["Sword",19,3.5,0.48,-1,"Steel",65],["Axe",28,3.0,0.72,-1,"Steel",95],
 ["Spear",22,5.0,0.57,-1,"Steel",95],["Greatsword",34,4.2,0.85,0,"Steel",130],
 ["Bow",22,15.0,0.65,1,"Wind",130],["Staff",26,12.0,0.7,2,"Arcane",130],
 ["Dagger",14,2.7,0.25,3,"Venom",115],["Grimoire",24,11.0,0.68,4,"Spirit",125],
 ["Warhammer",36,3.8,0.95,5,"Holy",130],["Crossbow",34,13.0,1.05,-1,"Steel",180],
 ["Flame Sword",32,4.0,0.55,-1,"Fire",260],["Frost Spear",30,5.7,0.6,-1,"Ice",270],
 ["Thunder Bow",35,17.0,0.65,1,"Storm",330],["Ember Staff",39,13.0,0.7,2,"Fire",330]
]
const ZONES = [
 ["Last Sanctuary",Color("#435b43"),Color("#b9a36b"),"Sanctuary",0],
 ["Whispering Wilds",Color("#273d32"),Color("#65caaa"),"Bramble Sentinel",1],
 ["Ashen Wasteland",Color("#806041"),Color("#ffc66b"),"Sand Tyrant",4],
 ["Frostbound Peaks",Color("#546f82"),Color("#9de8ff"),"Frostwyr",7],
 ["Hollow Marsh",Color("#364a36"),Color("#a1dc6d"),"Venomrax",10],
 ["Infernal Expanse",Color("#422c30"),Color("#ff683d"),"Ignaroth",13],
 ["Drakath's Dominion",Color("#342b4d"),Color("#c093ff"),"Drakath",17]
]
const MOBS = ["bestiary/Skeleton_Warrior.glb","bestiary/green-blob.glb","bestiary/mushnub.glb","trail/goblin.glb","bestiary/scorpion.glb","trail/boar.glb","bestiary/mimic.glb","bestiary/ghost-skull.glb","trail/bear.glb","trail/stone_golem.glb","bestiary/spider-cc0.glb","bestiary/Skeleton_Rogue.glb","bestiary/goleling-evolved.glb","trail/lava_slime.glb","bestiary/spider-queen.glb","bestiary/scorpion.glb","trail/stone_golem.glb","crossover/fire-dragon.glb"]
const RARITY = ["Common","Uncommon","Rare","Epic","Legendary","Mythic","Draconic"]
const COLORS = [Color("#dddddd"),Color("#66df8c"),Color("#78adff"),Color("#ca8cff"),Color("#ffcc63"),Color("#ff7272"),Color("#6cfff0")]
static func item(id:int, rarity:int=0) -> Dictionary:
 return {"id":id,"rarity":rarity,"plus":0,"bonus":randi_range(0,4+rarity*3)}
static func damage(i:Dictionary) -> float:
 return WEAPONS[int(i.id)][1] * (1.0+0.13*float(i.plus)+0.16*float(i.rarity)) + float(i.bonus)
static func item_name(i:Dictionary) -> String:
 return RARITY[int(i.rarity)]+" "+WEAPONS[int(i.id)][0]+" +"+str(i.plus)
