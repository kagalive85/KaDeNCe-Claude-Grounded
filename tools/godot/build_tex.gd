extends SceneTree
# Packs source images into compressed Texture2DArrays. Usage: godot --headless --path game -s ../tools/godot/build_tex.gd -- <dir> <prefix> <count> <out>
func _init():
	var a = OS.get_cmdline_user_args()
	var imgs: Array[Image] = []
	for i in int(a[2]):
		var im = Image.load_from_file("%s/%s%02d.png" % [a[0], a[1], i])
		im.generate_mipmaps()
		im.compress_from_channels(Image.COMPRESS_S3TC, Image.USED_CHANNELS_RGBA)
		imgs.append(im)
	var t = Texture2DArray.new()
	t.create_from_images(imgs)
	print(a[3], " ", ResourceSaver.save(t, a[3], ResourceSaver.FLAG_COMPRESS), " fmt ", imgs[0].get_format())
	quit()
