extends RefCounted
static func run(app):
 var d=OS.get_environment("GODOFX_REVIEW_TEST")
 var a=app.lab
 var r=app.review
 a.switch()
 await app.handle(d+"ref.mp4","video")
 assert(r.rows.size()==472)
 r.jump(325)
 r.first.value=300
 r.last.value=340
 r.write_kit(d+"kit.zip")
 r.reply.text='{"events":[{"frame":999,"kind":"Ring"}]}'
 r.validate()
 assert(r.pending.is_empty())
 r.reply.text='{"events":[{"frame":325,"kind":"Ring"},{"frame":329,"kind":"Flash"}]}'
 r.validate()
 assert(r.pending.size()==2)
 for i in 3:await RenderingServer.frame_post_draw
 app.get_viewport().get_texture().get_image().save_png(d+"review.png")
 r.commit()
 assert(app.layers.size()==8 and app.f==325 and app.valid({"version":1,"layers":app.layers}))
 app.seek(329)
 await RenderingServer.frame_post_draw
 app.history(false)
 assert(app.layers.size()==6)
 print("REVIEW OK")
 if FileAccess.file_exists(d+"fast.mp4"):
  await app.handle(d+"fast.mp4","video")
  assert(r.rows.size()==612 and abs(r.rows[600].time-10.)<.001)
  r.jump(600)
  r.sync_stage()
  assert(app.f==300)
  print("60 FPS OK")
 a.resume()
 a.set_view(2)
 a.toggle_grid()
 for i in a.arc.FORMS.size()-1:
  a.pick_form(i)
  var arr=a.arc.arc.mesh.surface_get_arrays(0)
  assert(arr[Mesh.ARRAY_VERTEX].size()==129*a.arc.sections)
  assert(arr[Mesh.ARRAY_INDEX].size()==768*(a.arc.sections-1))
  for v in arr[Mesh.ARRAY_VERTEX]:assert(v.is_finite())
  await a.handle(d+"shape%d.tres"%i,"mesh")
  for j in 3:await RenderingServer.frame_post_draw
  app.get_viewport().get_texture().get_image().save_png(d+"form%d.png"%i)
 await a.handle(d+"torus.json","save")
 a.pick_form(0)
 await a.handle(d+"torus.json","open")
 assert(a.arc.form==8)
 await a.handle(d+"torus.tscn","tscn")
 var scene=ResourceLoader.load(d+"torus.tscn","PackedScene",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
 assert(scene.get_node("Ribbon").mesh.get_surface_count()==1)
 assert(scene.get_node("AnimationPlayer").get_animation("Slash").track_get_key_count(0)==30)
 scene.free()
 print("9 SHAPES AND TSCN OK")
 app.get_tree().quit()
