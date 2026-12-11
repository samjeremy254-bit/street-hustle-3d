extends Node

signal mission_changed(title: String, objective: String, chapter: String)
signal message_changed(message: String)

const LENA_POSITION := Vector3(20.0, 0.0, 20.0)
const CENTER_POSITION := Vector3(148.0, 0.0, 20.0)
const SUPPLY_SITES := [
	Vector3(-64.0, 0.0, 24.0), Vector3(64.0, 0.0, -88.0), Vector3(-128.0, 0.0, 128.0)
]
const LEDGER_SITES := [
	Vector3(-151.0, 0.0, 20.0), Vector3(-145.0, 0.0, 23.0), Vector3(-147.0, 0.0, 16.0)
]

var stage := 0
var supplies_found := 0
var pages_found := 0

func _ready() -> void:
	_refresh()
	message_changed.emit("Six years away. One afternoon to help Lena keep Bayview's doors open.")

func target_position() -> Vector3:
	match stage:
		0, 4:
			return LENA_POSITION
		1:
			return SUPPLY_SITES[supplies_found]
		2:
			return CENTER_POSITION
		3:
			return LEDGER_SITES[pages_found]
		_:
			return Vector3.ZERO

func target_label() -> String:
	match stage:
		0, 4:
			return "Lena's Garage"
		1:
			return "Pantry supplies"
		2:
			return "Bayview Community Center"
		3:
			return "Ledger page"
		_:
			return ""

func collect(kind: String) -> void:
	if stage == 1 and kind == "supply":
		supplies_found += 1
		message_changed.emit("Supplies secured: %d / 3" % supplies_found)
		if supplies_found == 3:
			stage = 2
			message_changed.emit("All set. Take the supplies to the community center.")
	elif stage == 3 and kind == "ledger":
		pages_found += 1
		message_changed.emit("Ledger pages found: %d / 3" % pages_found)
		if pages_found == 3:
			stage = 4
			message_changed.emit("You have the proof. Bring it back to Lena.")
	_refresh()

func interact(player_position: Vector3) -> void:
	if stage == 5:
		message_changed.emit("Bayview is still yours to explore. Thanks for playing!")
		return
	var target := target_position()
	if Vector2(player_position.x, player_position.z).distance_to(Vector2(target.x, target.z)) > 4.2:
		message_changed.emit("Head to the highlighted location first.")
		return
	match stage:
		0:
			stage = 1
			message_changed.emit("Lena: \"I knew you'd come back. The pantry is empty and the neighborhood needs us.\"")
		2:
			stage = 3
			message_changed.emit("Lena: \"The developer says the old block is abandoned. Find the records that prove people still live here.\"")
		4:
			stage = 5
			message_changed.emit("Lena: \"This changes everything. Bayview gets a chance to choose its own future.\"")
	_refresh()

func _refresh() -> void:
	var title := ""
	var objective := ""
	var chapter := "BAYVIEW STORIES"
	match stage:
		0:
			title = "Homecoming"
			objective = "Meet Lena at the garage"
			chapter = "CHAPTER 1  /  THE OLD BLOCK"
		1:
			title = "A Better Deal"
			objective = "Collect pantry supplies  •  %d / 3" % supplies_found
			chapter = "CHAPTER 1  /  THE OLD BLOCK"
		2:
			title = "A Better Deal"
			objective = "Deliver the supplies to the community center"
			chapter = "CHAPTER 1  /  THE OLD BLOCK"
		3:
			title = "The Paper Trail"
			objective = "Find the neighborhood records  •  %d / 3" % pages_found
			chapter = "CHAPTER 2  /  THE PROMISE"
		4:
			title = "The Paper Trail"
			objective = "Bring the records back to Lena"
			chapter = "CHAPTER 2  /  THE PROMISE"
		5:
			title = "Bayview, Together"
			objective = "Story complete  •  Explore the city"
			chapter = "STORY COMPLETE"
	mission_changed.emit(title, objective, chapter)
