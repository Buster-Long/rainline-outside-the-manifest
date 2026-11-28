extends RefCounted

# A hooded signal on the equipment, visible both at a distance and while muted.
static func draw_face(canvas: CanvasItem, game: Node, at: Vector2, ready: bool, done: bool=false) -> void:
	var lamp=game.world.art.control_on if ready or done else game.world.art.control_off
	if ready:
		var pulse=0.5+0.5*cos(game.clock*4.2)
		var glow=game.combat.NativeFX.texture_for("arts_light")
		canvas.draw_texture_rect(glow,Rect2(at-Vector2(37,22),Vector2(74,44)),false,Color(1.0,0.78,0.34,0.27+0.38*pulse))
	var color=Color.WHITE if ready else (Color("aec2b8") if done else Color("68767a"))
	canvas.draw_texture_rect_region(lamp,Rect2(at-Vector2(9,10),Vector2(18,21)),Rect2(0,0,72,84),color)
