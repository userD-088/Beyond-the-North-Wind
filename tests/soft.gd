extends RefCounted
## Without a graphics card every look at a packed picture unpacks it again.
## Unpacking all of them once makes test pictures several times faster; they show the same.

const SHEETS := ["made.webp", "made_shape.jpg", "ground.webp", "ground_shape.jpg", "plants.webp", "trees.webp", "trees_shape.webp"]


static func unpack() -> void:
	for sheet: String in SHEETS:
		var t: Texture = load("res://assets/photo/" + sheet) if ResourceLoader.exists("res://assets/photo/" + sheet) else null
		if t == null:
			continue
		var layers: Array[Image] = []
		if t is TextureLayered:
			for i in t.get_layers():
				layers.append(t.get_layer_data(i))
		else:
			layers.append((t as Texture2D).get_image())
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: layers[i].decompress(), layers.size()))
		var plain := RenderingServer.texture_2d_layered_create(layers, RenderingServer.TEXTURE_LAYERED_2D_ARRAY) if t is TextureLayered else RenderingServer.texture_2d_create(layers[0])
		RenderingServer.texture_replace(t.get_rid(), plain)
