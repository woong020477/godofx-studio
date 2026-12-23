extends RefCounted
static func run(lab):
 var dir=OS.get_environment("BAKE_TEST")
 for j in 3:await RenderingServer.frame_post_draw
 await lab.handle(dir+"ribbon.json","open")
 lab.set_view(2)
 lab.seek(10)
 var path=dir+"GodoFX.tscn"
 await lab.handle(path,"tscn")
 print(lab.msg.text)
 assert(lab.frame==10 and lab.view==2 and not lab.busy)
 var loaded=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE)
 var instance=loaded.instantiate()
 var total=0
 var anim=instance.get_node("AnimationPlayer").get_animation("Slash")
 assert(anim.get_track_count()==2)
 for i in 30:
  lab.seek(i)
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  var saved=anim.track_get_key_value(0,i)
  assert(saved.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==lab.arc.arc.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
  var texture=anim.track_get_key_value(1,i).albedo_texture.get_image()
  var img=lab.output.get_texture().get_image()
  img.convert(Image.FORMAT_RGBA8)
  texture.convert(Image.FORMAT_RGBA8)
  var mat=anim.track_get_key_value(1,i)
  var rect=mat.get_meta("crop")
  total+=texture.get_data_size()
  var restored=Image.create(img.get_width(),img.get_height(),false,Image.FORMAT_RGBA8)
  restored.blit_rect(texture,Rect2i(Vector2i.ZERO,texture.get_size()),rect.position)
  assert(restored.get_data()==img.get_data())
 print("Cropped RGBA bytes: ",total)
 instance.free()
 print("30 BAKE FRAMES VERIFIED")
 lab.get_tree().quit()
