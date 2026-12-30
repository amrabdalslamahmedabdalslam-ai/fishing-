extends Node

const SKIN_ORDER := ["classic", "golden", "neon", "crimson", "emerald", "amethyst", "shadow", "frost", "solar", "mythic"]

const SKINS := {
	"classic": {"spd_mult": 1.0, "stam_mult": 1.0, "name": "مرجان الكلاسيك", "rarity": "عادي", "price": 0, "bio": "بطل الشعاب المرجانية الرشيق، متوازن وسهل التحكم.", "tint": Color(1.0, 1.0, 1.0), "flash": 0.0, "flash_col": Color.WHITE},
	"golden": {"spd_mult": 1.05, "stam_mult": 1.05, "name": "الذهبي الملكي", "rarity": "نادر", "price": 300, "bio": "حراشف ذهبية لامعة تلفت الأنظار في أعماق البحر.", "tint": Color(1.22, 1.04, 0.45), "flash": 0.14, "flash_col": Color(1.0, 0.88, 0.25)},
	"neon": {"spd_mult": 1.08, "stam_mult": 1.05, "name": "قرش النيون", "rarity": "نادر", "price": 500, "bio": "مضيء بلون سماوي كاشف وسط الظلام العميق.", "tint": Color(0.45, 1.08, 1.25), "flash": 0.18, "flash_col": Color(0.25, 0.95, 1.0)},
	"crimson": {"spd_mult": 1.1, "stam_mult": 1.08, "name": "أحمر الأعماق", "rarity": "نادر", "price": 700, "bio": "مقاتل الخندق البركاني بهيبة وحضور ناري قوي.", "tint": Color(1.28, 0.48, 0.48), "flash": 0.15, "flash_col": Color(1.0, 0.25, 0.25)},
	"emerald": {"spd_mult": 1.08, "stam_mult": 1.12, "name": "زمرد الشعاب", "rarity": "نادر", "price": 850, "bio": "سيد التمويه وسط الطحالب والشعاب الخضراء.", "tint": Color(0.45, 1.22, 0.68), "flash": 0.12, "flash_col": Color(0.25, 1.0, 0.55)},
	"amethyst": {"spd_mult": 1.12, "stam_mult": 1.1, "name": "بنفسجي القنديل", "rarity": "ممتاز", "price": 1000, "bio": "استمد بريقه السحري من قناديل البحر المتوهجة.", "tint": Color(0.95, 0.58, 1.25), "flash": 0.16, "flash_col": Color(0.8, 0.4, 1.0)},
	"shadow": {"spd_mult": 1.15, "stam_mult": 1.12, "name": "شبح الظلال", "rarity": "ممتاز", "price": 1200, "bio": "صياد ليلي هادئ يتحرك بخفة في أعمق نقطة.", "tint": Color(0.42, 0.46, 0.58), "flash": 0.10, "flash_col": Color(0.7, 0.85, 1.0)},
	"frost": {"spd_mult": 1.14, "stam_mult": 1.15, "name": "جليد القطب", "rarity": "ممتاز", "price": 1400, "bio": "زعيم المياه المتجمدة بلمعان بلوري ناصع.", "tint": Color(0.78, 0.98, 1.32), "flash": 0.18, "flash_col": Color(0.7, 0.95, 1.0)},
	"solar": {"spd_mult": 1.18, "stam_mult": 1.18, "name": "لهب الشمس", "rarity": "أسطوري", "price": 1700, "bio": "يحمل دفء الشمس فوق سطح البحر إلى الأعماق.", "tint": Color(1.32, 0.78, 0.28), "flash": 0.20, "flash_col": Color(1.0, 0.7, 0.15)},
	"mythic": {"spd_mult": 1.22, "stam_mult": 1.22, "name": "أسطورة المحيط", "rarity": "أسطوري", "price": 2200, "bio": "النخبة المطلقة لملك البحار بعد قهر كل التحديات.", "tint": Color(1.25, 1.15, 0.75), "flash": 0.25, "flash_col": Color(1.0, 0.95, 0.4)}
}

signal skin_changed(skin_id: String)

func _ready() -> void:
	EventBus.fish_eaten.connect(func(_t, pts, _pos): add_coins(maxi(1, int(pts / 10))))
	EventBus.item_collected.connect(func(it, _pos): if it == 1: add_coins(25))
	EventBus.oyster_pearl_collected.connect(func(_pos): add_coins(40))
	EventBus.mission_completed.connect(func(_id, _t, r): add_coins(int(r / 5)))

func get_coins() -> int:
	return int(SaveManager.data.get("coins", 0))

func add_coins(amt: int) -> void:
	if amt <= 0: return
	SaveManager.data["coins"] = get_coins() + amt
	SaveManager.save_game()

func is_owned(skin_id: String) -> bool:
	var owned: Array = SaveManager.data.get("owned_skins", ["classic"])
	return skin_id in owned

func get_active() -> String:
	return String(SaveManager.data.get("active_skin", "classic"))

func get_active_data() -> Dictionary:
	var sid := get_active()
	return SKINS.get(sid, SKINS["classic"])

func buy_or_equip(skin_id: String) -> bool:
	if not SKINS.has(skin_id): return false
	if is_owned(skin_id):
		SaveManager.data["active_skin"] = skin_id
		SaveManager.save_game()
		skin_changed.emit(skin_id)
		return true
	var price := int(SKINS[skin_id]["price"])
	if get_coins() >= price:
		SaveManager.data["coins"] = get_coins() - price
		var owned: Array = SaveManager.data.get("owned_skins", ["classic"])
		owned.append(skin_id)
		SaveManager.data["owned_skins"] = owned
		SaveManager.data["active_skin"] = skin_id
		SaveManager.save_game()
		skin_changed.emit(skin_id)
		return true
	return false
