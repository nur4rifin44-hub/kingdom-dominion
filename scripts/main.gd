extends Node2D
## KINGDOM DOMINION - vertical-slice foundation.
## Prototype only: local/offline, placeholder vector art, no production backend.

const GRID_W := 13
const GRID_H := 10
const TILE_W := 76.0
const TILE_H := 38.0
const ORIGIN := Vector2(640.0, 265.0)
const SAVE_PATH := "user://kingdom_save.json"

var gold: int = 500
var aether: int = 300
var selected_building := "Gold Mine"
var buildings: Array[Dictionary] = []
var status_text := "Pilih bangunan, lalu sentuh petak kosong."
var gold_label: Label
var aether_label: Label
var status_label: Label
var build_button: Button
var save_timer: Timer

func _ready() -> void:
    _load_game()
    _create_ui()
    save_timer = Timer.new()
    save_timer.wait_time = 5.0
    save_timer.timeout.connect(_on_save_timer_timeout)
    add_child(save_timer)
    save_timer.start()
    queue_redraw()

func _create_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    var panel := PanelContainer.new()
    panel.position = Vector2(18, 16)
    panel.size = Vector2(340, 112)
    layer.add_child(panel)

    var column := VBoxContainer.new()
    panel.add_child(column)

    var title := Label.new()
    title.text = "KINGDOM DOMINION"
    title.add_theme_font_size_override("font_size", 22)
    column.add_child(title)

    gold_label = Label.new()
    aether_label = Label.new()
    column.add_child(gold_label)
    column.add_child(aether_label)
    _refresh_resource_labels()

    var controls := HBoxContainer.new()
    controls.position = Vector2(18, 615)
    layer.add_child(controls)

    build_button = Button.new()
    build_button.text = "Bangun: Gold Mine"
    build_button.custom_minimum_size = Vector2(230, 58)
    build_button.pressed.connect(_cycle_building)
    controls.add_child(build_button)

    var save_button := Button.new()
    save_button.text = "Simpan"
    save_button.custom_minimum_size = Vector2(130, 58)
    save_button.pressed.connect(_save_game)
    controls.add_child(save_button)

    status_label = Label.new()
    status_label.position = Vector2(18, 575)
    status_label.text = status_text
    layer.add_child(status_label)

func _draw() -> void:
    # Simple stylized background and isometric build grid.
    draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color("#182b2b"))
    draw_circle(Vector2(1050, 115), 82, Color("#243b39"))
    for y in range(GRID_H):
        for x in range(GRID_W):
            var center := _grid_to_screen(Vector2i(x, y))
            var points := PackedVector2Array([
                center + Vector2(0, -TILE_H / 2),
                center + Vector2(TILE_W / 2, 0),
                center + Vector2(0, TILE_H / 2),
                center + Vector2(-TILE_W / 2, 0)
            ])
            var shade := Color("#34564a") if (x + y) % 2 == 0 else Color("#3b604f")
            draw_colored_polygon(points, shade)
            draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[3], points[0]]), Color("#6d9271"), 1.0)

    for building in buildings:
        _draw_building(building)

func _draw_building(building: Dictionary) -> void:
    var cell := Vector2i(int(building["x"]), int(building["y"]))
    var center := _grid_to_screen(cell)
    var color := Color("#d69b42")
    match String(building["type"]):
        "Kingdom Hall":
            color = Color("#c76e54")
        "Aether Extractor":
            color = Color("#6f9fe5")
        "Archer Tower":
            color = Color("#a6a8b4")
    var base := PackedVector2Array([
        center + Vector2(0, -22),
        center + Vector2(30, -7),
        center + Vector2(0, 8),
        center + Vector2(-30, -7)
    ])
    draw_colored_polygon(base, color.darkened(0.25))
    draw_colored_polygon(PackedVector2Array([
        center + Vector2(0, -54),
        center + Vector2(22, -39),
        center + Vector2(0, -24),
        center + Vector2(-22, -39)
    ]), color)
    draw_string(ThemeDB.fallback_font, center + Vector2(-34, 29), String(building["type"]), HORIZONTAL_ALIGNMENT_CENTER, 90, 12, Color.WHITE)

func _grid_to_screen(cell: Vector2i) -> Vector2:
    return ORIGIN + Vector2(
        (float(cell.x) - float(cell.y)) * TILE_W / 2.0,
        (float(cell.x) + float(cell.y)) * TILE_H / 2.0
    )

func _screen_to_grid(point: Vector2) -> Vector2i:
    var local := point - ORIGIN
    var gx := (local.x / (TILE_W / 2.0) + local.y / (TILE_H / 2.0)) / 2.0
    var gy := (local.y / (TILE_H / 2.0) - local.x / (TILE_W / 2.0)) / 2.0
    return Vector2i(roundi(gx), roundi(gy))

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed:
        _try_place_building(event.position)
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        _try_place_building(event.position)

func _try_place_building(screen_pos: Vector2) -> void:
    # Ignore taps on the top HUD and bottom controls.
    if screen_pos.y < 145 or screen_pos.y > 565:
        return
    var cell := _screen_to_grid(screen_pos)
    if cell.x < 0 or cell.y < 0 or cell.x >= GRID_W or cell.y >= GRID_H:
        return
    if _is_cell_occupied(cell):
        status_text = "Petak sudah terisi."
        _refresh_status()
        return

    var cost := _building_cost(selected_building)
    if gold < cost:
        status_text = "Gold tidak cukup. Dibutuhkan %d." % cost
        _refresh_status()
        return

    gold -= cost
    buildings.append({
        "type": selected_building,
        "x": cell.x,
        "y": cell.y,
        "level": 1
    })
    status_text = "%s berhasil dibangun." % selected_building
    _refresh_resource_labels()
    _refresh_status()
    _save_game()
    queue_redraw()

func _is_cell_occupied(cell: Vector2i) -> bool:
    for building in buildings:
        if int(building["x"]) == cell.x and int(building["y"]) == cell.y:
            return true
    return false

func _cycle_building() -> void:
    var choices := ["Gold Mine", "Aether Extractor", "Archer Tower", "Kingdom Hall"]
    var index := choices.find(selected_building)
    selected_building = choices[(index + 1) % choices.size()]
    build_button.text = "Bangun: " + selected_building
    status_text = "Mode bangun: " + selected_building
    _refresh_status()

func _building_cost(kind: String) -> int:
    match kind:
        "Kingdom Hall":
            return 0 if _has_building("Kingdom Hall") else 100
        "Aether Extractor":
            return 120
        "Archer Tower":
            return 150
        _:
            return 100

func _has_building(kind: String) -> bool:
    for building in buildings:
        if String(building["type"]) == kind:
            return true
    return false

func _refresh_resource_labels() -> void:
    if is_instance_valid(gold_label):
        gold_label.text = "Gold: %d" % gold
        aether_label.text = "Aether: %d" % aether

func _refresh_status() -> void:
    if is_instance_valid(status_label):
        status_label.text = status_text

func _on_save_timer_timeout() -> void:
    # Prototype economy: a small passive gold trickle.
    gold += 2
    _refresh_resource_labels()
    _save_game()

func _save_game() -> void:
    var data := {
        "gold": gold,
        "aether": aether,
        "buildings": buildings
    }
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(data))
        file.close()
        status_text = "Progres tersimpan."
        _refresh_status()

func _load_game() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        buildings = [{"type": "Kingdom Hall", "x": 6, "y": 4, "level": 1}]
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return
    var parsed = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) == TYPE_DICTIONARY:
        gold = int(parsed.get("gold", gold))
        aether = int(parsed.get("aether", aether))
        var saved_buildings = parsed.get("buildings", [])
        if typeof(saved_buildings) == TYPE_ARRAY:
            buildings.clear()
            for item in saved_buildings:
                if typeof(item) == TYPE_DICTIONARY:
                    buildings.append(item)
    if not _has_building("Kingdom Hall"):
        buildings.append({"type": "Kingdom Hall", "x": 6, "y": 4, "level": 1})
