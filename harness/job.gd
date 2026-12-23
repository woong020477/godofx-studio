extends RefCounted

static func fail(app,message):
 push_error(message)
 app.get_tree().quit(1)

static func run(app,path):
 var job=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not job is Dictionary or not job.has_all(["dest","source","mode","start","end","light"]):
  return fail(app,"Invalid job")
 var dir=job.dest
 var target=dir+"/effect.tscn"
 var lab=app.lab
 var report={"mode":job.mode}
 await RenderingServer.frame_post_draw
 if job.mode=="render":
  var data=JSON.parse_string(FileAccess.get_file_as_string(job.source))
  if not lab.valid(data):return fail(app,"Expected a Texture Lab ink2 composition")
  lab.apply(data)
  lab.set_view(2)
  for i in 3:await RenderingServer.frame_post_draw
  app.get_viewport().get_texture().get_image().save_png(dir+"/preview.png")
  await lab.handle(target,"tscn")
  report.profile=lab.arc.FORMS[lab.arc.form]
 elif job.mode=="extract":
  lab.switch()
  var r=app.review
  await r.scan(job.source)
  if r.rows.is_empty() or job.start<0 or job.end<job.start or job.end>=r.rows.size():
   return fail(app,"Import failed or range outside the clip")
  r.first.value=job.start
  r.last.value=job.end
  r.isolation.threshold.value=job.light
  await r.isolation.process_range()
  if r.isolation.directory=="":return fail(app,r.note.text)
  var records=[]
  for i in range(int(job.start),int(job.end)+1):
   var row=r.rows[i].duplicate()
   var data=JSON.parse_string(FileAccess.get_file_as_string(r.isolation.directory+"/%06d.json"%i))
   row.shapes=data.shapes
   row.vision=data.neural
   records.append(row)
  FileAccess.open(dir+"/tracks.json",FileAccess.WRITE).store_string(JSON.stringify(records))
  r.isolation.mode.select(4)
  r.jump(int((job.start+job.end)*.5))
  for i in 3:await RenderingServer.frame_post_draw
  app.get_viewport().get_texture().get_image().save_png(dir+"/preview.png")
  r.isolation.bake_range(target)
  report.source_frames=records.size()
 else:return fail(app,"Unknown mode")
 if not FileAccess.file_exists(target):return fail(app,"No scene written. Check visible contours and opacity.")
 var packed=ResourceLoader.load(target,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE)
 if not packed:return fail(app,"Scene reload failed")
 var scene=packed.instantiate()
 var animation=scene.get_node("AnimationPlayer").get_animation("Slash")
 report.duration=animation.length
 report.keys=animation.track_get_key_count(0)
 report.nonempty=0
 var last=-1.
 for i in report.keys:
  var t=animation.track_get_key_time(0,i)
  if t<=last:return fail(app,"Non-monotonic animation time")
  last=t
  var mesh=animation.track_get_key_value(0,i)
  if mesh==null:continue
  if not mesh.get_surface_count():return fail(app,"Empty mesh")
  var arrays=mesh.surface_get_arrays(0)
  for v in arrays[Mesh.ARRAY_VERTEX]:
   if not v.is_finite():return fail(app,"Invalid vertex")
  if arrays[Mesh.ARRAY_INDEX].size()%3!=0:return fail(app,"Bad indices")
  report.nonempty+=1
 scene.free()
 if not report.nonempty:return fail(app,"No mesh samples")
 FileAccess.open(dir+"/report.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print("GODOFX VERIFIED")
 app.get_tree().quit()
