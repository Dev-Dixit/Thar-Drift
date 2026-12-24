class_name WorkshopScreen
extends MenuScreen
## Spend marigolds on three improvements and six kite designs.

const GLIDE_PRICES: PackedInt32Array = [150, 400, 800]
const PULL_PRICES: PackedInt32Array = [120, 300, 650]
const CHANCE_PRICE: int = 1200

var _kites: Array = []
var _upgrades: Dictionary = {}
var _kite_buttons: Dictionary = {}


func _init(kites: Array) -> void:
	super("Workshop", true)
	_kites = kites
	var row: HBoxContainer = Style.row(18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content.add_child(row)
	var left: VBoxContainer = Style.column(14)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(left)
	left.add_child(_make_upgrade("glide", "Longer glide", "The kite carries you further"))
	left.add_child(_make_upgrade("pull", "Marigold pull", "Flowers drift towards you"))
	left.add_child(_make_upgrade("chance", "Second chance", "The kite saves you once per run"))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	row.add_child(grid)
	for entry: Dictionary in kites:
		grid.add_child(_make_kite(entry))


func _make_upgrade(id: String, title: String, about: String) -> Control:
	var card: PanelContainer = Style.panel(Style.PANEL, 26.0, 16.0)
	var line: HBoxContainer = Style.row(14)
	card.add_child(line)
	var words: VBoxContainer = Style.column(2)
	words.custom_minimum_size.x = 232
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(Style.label(title, 27, Style.CREAM, true))
	var small: Label = Style.label(about, 19, Style.SOFT)
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(small)
	var bar: GoalBar = GoalBar.new(9.0)
	words.add_child(bar)
	line.add_child(words)
	var buy: Button = tap(Style.button("0", true, 24), "buy", id)
	buy.custom_minimum_size = Vector2(122, 68)
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(buy)
	_upgrades[id] = {"button": buy, "bar": bar}
	return card


func _make_kite(entry: Dictionary) -> Control:
	var card: PanelContainer = Style.panel(Style.PANEL, 24.0, 10.0)
	var list: VBoxContainer = Style.column(3)
	card.add_child(list)
	var stage: Control = Control.new()
	stage.custom_minimum_size = Vector2(128, 112)
	var kite: MeshInstance2D = MeshInstance2D.new()
	kite.mesh = KiteView.draw_kite(entry)
	kite.material = Icons.soft_material()
	kite.scale = Vector2(50, 50)
	kite.position = Vector2(64, 55)
	kite.rotation = 0.18
	stage.add_child(kite)
	list.add_child(stage)
	var name: Label = Style.label(entry["name"], 21)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(name)
	var buy: Button = tap(Style.button("0", true, 22), "kite", entry["id"])
	buy.custom_minimum_size = Vector2(128, 64)
	list.add_child(buy)
	_kite_buttons[entry["id"]] = buy
	return card


static func price_of(id: String, profile: Profile) -> int:
	match id:
		"glide":
			return GLIDE_PRICES[profile.glide_level] if profile.glide_level < 3 else -1
		"pull":
			return PULL_PRICES[profile.pull_level] if profile.pull_level < 3 else -1
	return -1 if profile.second_chance else CHANCE_PRICE


func refresh(profile: Profile) -> void:
	super(profile)
	var parts: Dictionary = {"glide": float(profile.glide_level) / 3.0, "pull": float(profile.pull_level) / 3.0, "chance": 1.0 if profile.second_chance else 0.0}
	for id: String in _upgrades:
		var price: int = price_of(id, profile)
		var button: Button = _upgrades[id]["button"]
		button.text = "Full" if price < 0 else Style.number(price)
		button.disabled = price < 0 or price > profile.flowers
		(_upgrades[id]["bar"] as GoalBar).show_part(parts[id])
	for entry: Dictionary in _kites:
		var button: Button = _kite_buttons[entry["id"]]
		var owned: bool = profile.kites.has(entry["id"])
		var flying: bool = profile.kite == entry["id"]
		var price: int = entry["price"]
		button.text = "Flying" if flying else "Fly" if owned else Style.number(price)
		button.disabled = flying or (not owned and price > profile.flowers)
