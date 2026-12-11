extends SceneTree
## Génère icon.ico (icône de l'exe Windows) à partir de icon.svg.
## godot --headless --path . -s res://outils/generer_icone.gd
## Format ICO avec images PNG intégrées (16, 32, 48, 64, 128, 256 px).

const TAILLES: Array[int] = [16, 32, 48, 64, 128, 256]


func _initialize() -> void:
	var svg := FileAccess.get_file_as_string("res://icon.svg")
	var images: Array[PackedByteArray] = []
	for t in TAILLES:
		var img := Image.new()
		img.load_svg_from_string(svg, t / 256.0)
		images.append(img.save_png_to_buffer())

	var ico := StreamPeerBuffer.new()
	ico.big_endian = false
	ico.put_u16(0)   # réservé
	ico.put_u16(1)   # type : icône
	ico.put_u16(TAILLES.size())
	var decalage := 6 + 16 * TAILLES.size()
	for i in TAILLES.size():
		var t := TAILLES[i]
		ico.put_u8(0 if t >= 256 else t)
		ico.put_u8(0 if t >= 256 else t)
		ico.put_u8(0)    # palette
		ico.put_u8(0)    # réservé
		ico.put_u16(1)   # plans
		ico.put_u16(32)  # bits par pixel
		ico.put_u32(images[i].size())
		ico.put_u32(decalage)
		decalage += images[i].size()
	for donnees in images:
		ico.put_data(donnees)

	var f := FileAccess.open("res://icon.ico", FileAccess.WRITE)
	f.store_buffer(ico.data_array)
	f.close()
	print("icon.ico généré (", ico.data_array.size(), " octets)")
	quit()
