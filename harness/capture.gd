extends SceneTree

func _initialize():
 call_deferred("capture")

func capture():
 var args = OS.get_cmdline_user_args()
 var target = args[0]
 var dest = args[1]
 var count = int(args[2])
 root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
 if change_scene_to_file(target) != OK:
  quit(1)
  return
 await scene_changed
 var stats = []
 var prev = PackedByteArray()
 for n in count:
  if args.size() >= 7 and float(args[3]) != 0.0 and n == 0:
   var cam = root.get_camera_3d()
   if not cam:
    push_error("Angle review requires a Camera3D")
    quit(3)
    return
   var pivot = Vector3(float(args[4]),float(args[5]),float(args[6]))
   var turn = Basis(Vector3.UP, deg_to_rad(float(args[3])))
   cam.global_transform = Transform3D(turn * cam.global_basis, pivot + turn * (cam.global_position - pivot))
  await RenderingServer.frame_post_draw
  var img = root.get_texture().get_image()
  if img == null or img.save_png(dest + "/%04d.png" % n) != OK:
   quit(2)
   return
  img.resize(160, 90, Image.INTERPOLATE_BILINEAR)
  img.convert(Image.FORMAT_RGB8)
  var pixels = img.get_data()
  var light = 0.
  var clipped = 0
  var edge = 0
  var change = 0.
  var active = 0
  for i in 14400:
   var j = i * 3
   var r = pixels[j]
   var g = pixels[j+1]
   var b = pixels[j+2]
   light += r*.2126 + g*.7152 + b*.0722
   if mini(r,mini(g,b)) >= 248: clipped += 1
   if (i%160 < 2 or i%160 >= 158 or i < 320 or i >= 14080) and maxi(r,maxi(g,b)) >= 230: edge += 1
   if n:
    var d = abs(r-prev[j])+abs(g-prev[j+1])+abs(b-prev[j+2])
    change += d
    if d > 40: active += 1
  stats.append({"frame":n,"luma":light/14400,"white":clipped/14400.0,"edge":edge/984.0,"delta":change/43200,"moving":active/14400.0})
  prev = pixels
 var out = FileAccess.open(dest + "/metrics.json", FileAccess.WRITE)
 out.store_string(JSON.stringify(stats))
 out.close()
 print("CAPTURE COMPLETE")
 quit()
