extends RefCounted
const Seg=preload("res://segment.gd")
var ui
var directory=""
var tracked_lo=0
var tracked_hi=-1
var data={}
var mode=OptionButton.new()
var brush=OptionButton.new()
var threshold=SpinBox.new()
var job=Thread.new()
var run_button
var draw_layer=TextureRect.new()
var badges=[]
var source=""
var dirty=false
func setup(host):
 ui=host
 run_button=ui.btn("Separate FX",338,16,140,process_range)
 ui.put(threshold,487,16,116)
 threshold.prefix="Light"
 threshold.max_value=250
 threshold.min_value=25
 threshold.value=145
 threshold.tooltip_text="Lower to include dim light. Re-run Separate FX after changes."
 ui.put(mode,610,16,152)
 for t in ["Source","Overlay","Character","Effects","Track IDs"]:mode.add_item(t)
 mode.item_selected.connect(func(_i):paint_preview())
 ui.put(brush,769,16,134)
 for t in ["Inspect","Paint actor","Paint FX","Erase"]:brush.add_item(t)
 ui.btn("3D → Lab",619,655,105,transfer)
 ui.btn("TSCN",731,655,74,export_range)
 ui.put(draw_layer,28,74,955,525)
 draw_layer.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 draw_layer.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 draw_layer.gui_input.connect(stroke)
 draw_layer.tooltip_text="Mint = character   •   Amber = FX   •   Paint with left mouse, release to save"
 for j in 8:
  var l=ui.title("",0,0,74,"ffffff")
  l.mouse_filter=Control.MOUSE_FILTER_IGNORE
  l.add_theme_color_override("font_outline_color",Color.BLACK)
  l.add_theme_constant_override("outline_size",6)
  l.hide()
  badges.append(l)
func process_range():
 if job.is_started() or ui.worker.is_started():return
 var lo=int(ui.first.value)
 var hi=int(ui.last.value)
 if ui.rows.is_empty() or lo>hi:
  ui.note.text="Import a video and set In ≤ Out."
  return
 ui.jump(lo)
 var path=ui.ui.folder+"/isolate_%d"%int(threshold.value)
 ui.note.text="Separating F%d–%d locally. Hand corrections are preserved."%[lo,hi]
 run_button.disabled=true
 var code=job.start(Seg.run.bind(ui.ui.folder,path,lo,hi,int(threshold.value),ProjectSettings.globalize_path("res://person.swift")))
 if code!=OK:
  run_button.disabled=false
  ui.note.text="Cannot start segmentation."
  return
 while job.is_alive():await ui.get_tree().process_frame
 var ok=job.wait_to_finish()
 run_button.disabled=false
 if not ok:
  ui.note.text="Segmentation failed. Check capture files and storage."
  return
 directory=path
 tracked_lo=lo
 tracked_hi=hi
 mode.select(1)
 ui.jump(lo)
 ui.note.text="F%d–%d   •   %s\nMint = actor, amber = FX. Correct with Paint. 3D → Lab imports up to 28 frames from the playhead."%[lo,hi,"Vision + contrast" if data.get("neural",false) else "Contrast fallback"]
func reset():
 directory=""
 data={}
 source=""
 mode.select(0)
 for l in badges:l.hide()
 draw_layer.texture=null
 brush.select(0)
func load_index(i):
 dirty=false
 data={}
 for l in badges:l.hide()
 draw_layer.texture=null
 if directory=="":return
 source=directory+"/%06d"%i
 if not FileAccess.file_exists(source+".json") or not FileAccess.file_exists(source+".png"):return
 var im=Image.load_from_file(source+".png")
 if not im:return
 im.convert(Image.FORMAT_L8)
 data=JSON.parse_string(FileAccess.get_file_as_string(source+".json"))
 data.w=im.get_width()
 data.h=im.get_height()
 data.labels=im.get_data()
 paint_preview()
func paint_preview():
 for l in badges:l.hide()
 draw_layer.texture=null
 if mode.selected==0 or data.is_empty():return
 var pixels=PackedByteArray()
 pixels.resize(data.w*data.h*4)
 var palette=[Color.TRANSPARENT,Color("42eebb99"),Color("ffae4599")]
 if mode.selected==4:
  var scale=minf(draw_layer.size.x/data.w,draw_layer.size.y/data.h)
  var to_canvas=minf(850./data.w,425./data.h)
  for s in data.shapes:
   if not s.has("lane"):continue
   var label=badges[int(s.lane)]
   var center=preload("res://tracking.gd").describe(s).center
   label.position=draw_layer.position+draw_layer.size*.5+(center-Vector2(425,212.5))*scale/to_canvas-Vector2(21,18)
   label.text="L%d · #%d"%[int(s.lane)+1,int(s.track)]
   label.show()
 if mode.selected in [2,3]:
  palette=[Color("0b0e17"),Color("0b0e17"),Color("0b0e17")]
  palette[mode.selected-1]=Color.TRANSPARENT
 for i in data.labels.size():pixels.encode_u32(i*4,palette[data.labels[i]].to_abgr32())
 var im=Image.create_from_data(data.w,data.h,false,Image.FORMAT_RGBA8,pixels)
 draw_layer.texture=ImageTexture.create_from_image(im)
func stroke(e):
 if data.is_empty() or brush.selected==0 or job.is_started() or ui.playing:return
 if e is InputEventMouseButton and not e.pressed and dirty:
  save_paint()
  return
 if not ((e is InputEventMouseButton and e.button_index==1 and e.pressed) or (e is InputEventMouseMotion and e.button_mask&1)):return
 var scale=minf(draw_layer.size.x/data.w,draw_layer.size.y/data.h)
 var p=(e.position-draw_layer.size*.5)/scale+Vector2(data.w,data.h)*.5
 for y in range(maxi(0,int(p.y)-4),mini(data.h,int(p.y)+5)):
  for x in range(maxi(0,int(p.x)-4),mini(data.w,int(p.x)+5)):
   if p.distance_squared_to(Vector2(x,y))<=16:data.labels[y*data.w+x]=brush.selected%3
 dirty=true
 if mode.selected==0:mode.select(1)
 paint_preview()
func save_paint():
 var image=Seg.load_frame(ui.path_at(ui.idx).get_basename())
 if not image:return
 data.rgb=image.get_data()
 dirty=false
 if not Seg.save(Seg.contours(data),source,true):ui.note.text="Mask update failed."
 else:
  if ui.idx>=tracked_lo and ui.idx<=tracked_hi:
   preload("res://tracking.gd").update(directory,tracked_lo,tracked_hi)
   load_index(ui.idx)
  ui.note.text="F%d saved   •   %d FX contours"%[ui.idx,data.shapes.size()]
func transfer():
 if data.is_empty() or job.is_started():
  ui.note.text="Run Separate FX for this frame first."
  return
 var start=ui.idx
 if start<int(ui.first.value) or start>int(ui.last.value) or start<tracked_lo or start>tracked_hi:
  ui.note.text="Seek inside In–Out before import."
  return
 var end=mini(start+27,mini(tracked_hi,int(ui.last.value)))
 var frames=[]
 var maximum=0
 for i in range(start,end+1):
  var path=directory+"/%06d.json"%i
  if not FileAccess.file_exists(path):break
  var shapes=JSON.parse_string(FileAccess.get_file_as_string(path)).shapes
  var slots={}
  for shape in shapes:
   var lane=int(shape.get("lane",slots.size()))
   slots[lane]=shape
   maximum=maxi(maximum,lane+1)
  frames.append(slots)
 if maximum==0:
  ui.note.text="No usable contours. Select a brighter section or paint FX."
  return
 var lab=ui.ui.lab
 lab.snap()
 lab.playing=false
 lab.rows=[]
 var first_visible=-1
 for j in maximum:
  var row=lab.brush(0,"ffffff",.04,0,1.,0,29)
  lab.init_row(row)
  row.tracks={"mask":[],"opacity":[],"color":[]}
  row.modes={"mask":"Hold","opacity":"Hold","color":"Hold"}
  row.ids=[]
  row.areas=[]
  for t in 28:
   var shapes=frames[t] if t<frames.size() else {}
   var live=shapes.has(j)
   if live and (first_visible<0 or t<first_visible):first_visible=t
   row.areas.append(shapes[j].area if live else 0.)
   row.ids.append(int(shapes[j].get("track",-1)) if live else -1)
   row.tracks.mask.append([t+1,shapes[j].knots if live else []])
   row.tracks.opacity.append([t+1,1. if live else 0.])
   row.tracks.color.append([t+1,shapes[j].color if live else "ffffff"])
  row.color=row.tracks.color[maxi(0,first_visible)][1]
  row.modes.mask="Linear"
  lab.rows.append(row)
 lab.arc.form=9
 lab.forms.select(9)
 lab.depth=.045
 lab.tilt=12.
 lab.turn=-14.
 lab.frame=first_visible+1
 lab.pen.set_tool("")
 lab.choose(0)
 lab.set_view(2)
 lab.pick("mask")
 ui.close()
 lab.resume()
 lab.msg.text="F%d–%d   •   Mask to edit outlines   •   Depth for thickness   •   Undo restores prior work"%[start,start+frames.size()-1]

func export_range():
 if directory=="" or job.is_started():
  ui.note.text="Run Separate FX first."
  return
 var dialog=FileDialog.new()
 dialog.access=FileDialog.ACCESS_FILESYSTEM
 dialog.file_mode=FileDialog.FILE_MODE_SAVE_FILE
 dialog.filters=PackedStringArray(["*.tscn"])
 dialog.current_file="GodoFXContours.tscn"
 ui.add_child(dialog)
 dialog.file_selected.connect(bake_range)
 dialog.visibility_changed.connect(func():
  if not dialog.visible:dialog.queue_free())
 dialog.popup_centered(Vector2i(830,530))

func bake_range(path):
 var lo=int(ui.first.value)
 var hi=int(ui.last.value)
 if lo>hi or directory=="" or job.is_started():return
 if lo<tracked_lo or hi>tracked_hi:
  ui.note.text="Run Separate FX over this entire range first."
  return
 if not path.to_lower().ends_with(".tscn"):path+=".tscn"
 var meshes=[]
 var materials=[]
 var times=[]
 var peak=-1
 var previous=[]
 var paint=StandardMaterial3D.new()
 paint.vertex_color_use_as_albedo=true
 paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 paint.cull_mode=BaseMaterial3D.CULL_DISABLED
 for i in range(lo,hi+1):
  var file=directory+"/%06d.json"%i
  if not FileAccess.file_exists(file):
   ui.note.text="Missing F%d. Run Separate FX over In–Out."%i
   return
  var shapes=JSON.parse_string(FileAccess.get_file_as_string(file)).shapes
  var time=ui.rows[i].time-ui.rows[lo].time
  if not times.is_empty():time=maxf(time,times[-1]+.0001)
  if previous.size() and time-times[-1]>.025:
   var mid_paths=[]
   var mid_colors=[]
   var changed=false
   for a in previous:
    var mid=a
    for b in shapes:
     if a.has("track") and a.track==b.get("track",-1):
      mid=preload("res://tracking.gd").between(a,b,.5)
      if mid.knots!=a.knots:changed=true
      break
    mid_paths.append(mid.knots)
    mid_colors.append(mid.color)
   if changed:
    var extra=preload("res://solid.gd").make(mid_paths,.045,null,mid_colors)
    if extra:
     meshes.append(extra)
     materials.append(paint)
     times.append((times[-1]+time)*.5)
  previous=shapes
  var paths=[]
  var colors=[]
  for shape in shapes:
   paths.append(shape.knots)
   colors.append(shape.color)
  var mesh=preload("res://solid.gd").make(paths,.045,null,colors)
  if mesh and peak<0:peak=meshes.size()
  meshes.append(mesh)
  materials.append(paint)
  times.append(time)
 if peak<0:
  ui.note.text="No contours to export."
  return
 var duration=1./30.
 if hi+1<ui.rows.size():duration=ui.rows[hi+1].time-ui.rows[hi].time
 elif hi>0:duration=ui.rows[hi].time-ui.rows[hi-1].time
 times.append(times[-1]+maxf(.0001,duration))
 var err=preload("res://scene_bake.gd").pack_scene(meshes,materials,peak,path,times)
 ui.note.text="Saved %d mesh keys to "%meshes.size()+path.get_file() if err==OK else "Export failed."
