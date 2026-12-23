extends RefCounted
static func shot(app,path):
 for i in 3:await RenderingServer.frame_post_draw
 app.get_viewport().get_texture().get_image().save_png(path)
static func run(app):
 var d=OS.get_environment("GODOFX_ISO_TEST")
 var a=app.lab
 var r=app.review
 a.switch()
 await app.handle(d+"ref.mp4","video")
 r.first.value=44
 r.last.value=67
 await r.isolation.process_range()
 print("SEG ",r.isolation.directory," ",r.note.text)
 for i in range(44,68):
  r.jump(i)
  assert(not r.isolation.data.is_empty())
  print(i," ",r.isolation.data.labels.count(1)," ",r.isolation.data.labels.count(2)," ",r.isolation.data.shapes.size())
  if i in [48,57,60,67]:await shot(app,d+"seg%d.png"%i)
 r.jump(57)
 r.isolation.mode.select(4)
 r.isolation.paint_preview()
 await shot(app,d+"tracks.png")
 r.write_kit(d+"separated.zip")
 var old_source=r.isolation.source
 r.isolation.source=d+"manual"
 var press=InputEventMouseButton.new()
 press.position=Vector2(20,80)
 press.button_index=1
 press.pressed=true
 r.isolation.brush.select(2)
 r.isolation.stroke(press)
 press.pressed=false
 r.isolation.stroke(press)
 assert(JSON.parse_string(FileAccess.get_file_as_string(d+"manual.json")).edited)
 r.isolation.source=old_source
 r.isolation.brush.select(0)
 r.isolation.bake_range(d+"range.tscn")
 var baked=ResourceLoader.load(d+"range.tscn","PackedScene",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
 var track=baked.get_node("AnimationPlayer").get_animation("Slash")
 assert(track.track_get_key_count(0)>24 and abs(track.length-.8)<.001)
 for i in 24:
  var key=track.track_find_key(0,i/30.,Animation.FIND_MODE_NEAREST)
  assert(abs(track.track_get_key_time(0,key)-i/30.)<.0001)
 for i in track.track_get_key_count(0):
  var surface=track.track_get_key_value(0,i)
  assert(surface and surface.surface_get_array_len(0)>0)
  var arr=surface.surface_get_arrays(0)
  var edges={}
  var ids=arr[Mesh.ARRAY_INDEX]
  for j in range(0,ids.size(),3):
   for k in 3:
    var x=arr[Mesh.ARRAY_VERTEX][ids[j+k]]
    var y=arr[Mesh.ARRAY_VERTEX][ids[j+(k+1)%3]]
    var edge=[x,y] if x<y else [y,x]
    edges[edge]=edges.get(edge,0)+1
  for count in edges.values():assert(count%2==0)
 print(track.track_get_key_count(0)," closed meshes")
 baked.free()
 r.jump(44)
 r.isolation.transfer()
 assert(a.arc.form==9 and a.valid(a.state()))
 a.seek(14)
 a.toggle_grid()
 await shot(app,d+"iso.png")
 await a.handle(d+"iso.json","save")
 await a.handle(d+"iso.tres","mesh")
 a.tool("mask")
 await shot(app,d+"mask.png")
 a.restore(false)
 assert(a.arc.form==0)
 await a.handle(d+"iso.json","open")
 assert(a.arc.form==9)
 a.set_view(2)
 await a.handle(d+"iso.tscn","tscn")
 print(a.msg.text)
 var scene=ResourceLoader.load(d+"iso.tscn","PackedScene",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
 var anim=scene.get_node("AnimationPlayer").get_animation("Slash")
 assert(anim.track_get_key_count(0)==60 and anim.track_get_key_value(0,28)!=null and anim.track_get_key_value(0,52)==null)
 scene.free()
 print("SEGMENT OK")
 app.get_tree().quit()
