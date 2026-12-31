extends SceneTree
## Writes the licences of everything that travels with the game into one text file (called by export.sh).


func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_line("Jenseits des Nordwindes / Beyond the North Wind\n\nDas Spiel nutzt die Godot Engine und zwei freie Schriften. Hier stehen ihre Lizenzen.\nThe game uses the Godot Engine and two free typefaces. These are their licences.\n")
	f.store_line("Oberflächen von Holz, Stein, Boden, Rinde und Blättern beruhen auf Fotos von Poly Haven (polyhaven.com) und ambientCG (ambientcg.com),\ndie Körper der Menschen auf Grundformen von MakeHuman (makehumancommunity.org). Alle drei sind unter CC0 1.0 freigegeben.\nSurfaces of wood, stone, soil, bark and leaves are based on photographs by Poly Haven and ambientCG, human bodies on base shapes by MakeHuman.\nAll three are released under CC0 1.0: https://creativecommons.org/publicdomain/zero/1.0/\n")
	for file in ["OFL-alegreya-sans.txt", "OFL-nordwind-titel.txt"]:
		f.store_line("%s\n%s\n" % ["=".repeat(78), FileAccess.get_file_as_string("res://assets/fonts/" + file).strip_edges()])
	f.store_line("%s\nGodot Engine\n\n%s\n" % ["=".repeat(78), Engine.get_license_text().strip_edges()])
	for part: Dictionary in Engine.get_copyright_info():
		f.store_line("- " + part.name)
		for piece: Dictionary in part.parts:
			f.store_line("    %s\n    %s" % ["\n    ".join(piece.copyright), piece.license])
	var texts := Engine.get_license_info()
	for name: String in texts:
		f.store_line("\n%s\n%s\n\n%s" % ["-".repeat(78), name, texts[name].strip_edges()])
	quit()
