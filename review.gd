extends Control
var ui
var isolation=preload("res://isolate.gd").new()
var rows=[]
var idx=0
var worker=Thread.new()
var picture=TextureRect.new()
var stats=Label.new()
var note=Label.new()
var trace=preload("res://trace.gd").new()
var field=SpinBox.new()
var reply=TextEdit.new()
var pending=[]
var go
var apply_btn
var clip=""
var playing=false
var clock=0.
var first=SpinBox.new()
var last=SpinBox.new()
func put(a,x,y,w,h=36):
 add_child(a)
 a.position=Vector2(x,y)
 a.size=Vector2(w,h)
 return a
func btn(t,x,y,w,cb):
 var b=put(Button.new(),x,y,w)
 b.text=t
 b.focus_mode=FOCUS_NONE
 b.pressed.connect(cb)
 return b
func title(t,x,y,w,c="a0adca"):
 var l=put(Label.new(),x,y,w)
 l.text=t
 l.modulate=Color(c)
 return l
func setup(host):
 ui=host
 size=Vector2(1440,900)
 put(ColorRect.new(),0,0,1440,900).color=Color("10141e")
 title("◈   GODOFX    /    REFERENCE LAB",30,16,340,"81e5d4").add_theme_font_size_override("font_size",19)
 btn("Import video",974,16,143,ui.file.bind("video"))
 btn("Show captures",1125,16,144,func():
  if rows.size():OS.shell_open(ui.folder))
 btn("Sequencer   →",1277,16,135,close)
 put(ColorRect.new(),28,74,955,525).color=Color("080a10")
 picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 put(picture,28,74,955,525)
 put(stats,39,608,942)
 btn("−1",30,655,60,step.bind(-1))
 go=btn("Play",98,655,80,toggle)
 btn("+1",186,655,60,step.bind(1))
 put(field,258,655,120)
 field.value_changed.connect(func(v):jump(int(v)))
 btn("Prev peak",390,655,106,peak.bind(-1))
 btn("Next peak",504,655,106,peak.bind(1))
 btn("Sync to stage",811,655,172,sync_stage)
 title("LUMINANCE",32,700,130,"75e3cd")
 title("FRAME CHANGE    /    Click or drag to seek",168,700,430,"ffab72")
 trace.lab=self
 put(trace,31,740,950,113)
 put(ColorRect.new(),1004,74,408,779).color=Color("1c2230")
 title("AI EXCHANGE    /    LOCAL FILES",1024,89,360,"81e5d4")
 title("Share captures, measurements and a prompt.\nNo automatic uploads.",1024,137,368)
 put(first,1024,194,111)
 put(last,1144,194,111)
 first.prefix="In"
 last.prefix="Out"
 btn("AI kit ZIP",1263,194,126,save_kit)
 title("Paste a GodoFX JSON reply or open a file.",1024,254,370)
 put(reply,1024,299,365,318)
 reply.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
 reply.placeholder_text='{"events":[{"frame":12,"kind":"Ring","power":1.2,"color":"82eadd"}]}'
 reply.text_changed.connect(clear_plan)
 btn("Open JSON",1024,633,116,open_reply)
 btn("Validate",1149,633,111,validate)
 apply_btn=btn("Apply",1270,633,119,commit)
 apply_btn.disabled=true
 put(note,1024,686,365,145)
 note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 note.modulate=Color("9cebdc")
 note.text="Import a local clip to start."
 isolation.setup(self)
 hide()
func enter():
 ui.running=false
 show()
 if rows.size():jump(idx if isolation.directory!="" else nearest(ui.f/30.))
func close():
 playing=false
 go.text="Play"
 hide()
func scan(path):
 if worker.is_started() or isolation.job.is_started():return
 enter()
 playing=false
 note.text="Capturing and measuring source frames…"
 ui.status.text=note.text
 if worker.start(preload("res://reference_scan.gd").scan.bind(path))!=OK:
  note.text="Could not start analysis."
  return
 while worker.is_alive():await get_tree().process_frame
 var data=worker.wait_to_finish()
 if data.is_empty():
  note.text="Import failed. Check the clip, free space and FFmpeg."
  ui.status.text=note.text
  return
 isolation.reset()
 ui.folder=data[0]
 rows=data[1]
 clip=path.get_file()
 reply.clear()
 clear_plan()
 for box in [first,last,field]:box.max_value=rows.size()-1
 first.value=0
 last.value=rows.size()-1
 ui.end=maxi(ui.end,mini(599,roundi(rows[-1].time*30.)))
 ui.seek(0)
 ui.layout(1)
 jump(0)
 note.text="%s\n%d source frames. Stage uses the first 20 s at 30 fps. All frames available here."%[clip,rows.size()]
 ui.status.text="%d frames   •   Reference Lab"%rows.size()
func _exit_tree():
 if isolation.job.is_started():isolation.job.wait_to_finish()
 isolation.ui=null
 if worker.is_started():worker.wait_to_finish()
func nearest(t):
 var a=0
 var b=rows.size()-1
 while a<b:
  var m=(a+b)/2
  if rows[m].time<t:a=m+1
  else:b=m
 if a and t-rows[a-1].time<rows[a].time-t:return a-1
 return a
func path_at(i):return ui.folder+"/%06d.jpg"%i
func image_at(i):
 var path=path_at(i)
 if not FileAccess.file_exists(path):return null
 return ImageTexture.create_from_image(Image.load_from_file(path))
func jump(i,pause=true):
 if rows.is_empty():return
 if pause:
  playing=false
  go.text="Play"
 idx=clampi(i,0,rows.size()-1)
 field.set_value_no_signal(idx)
 var a=rows[idx]
 picture.texture=image_at(idx)
 isolation.load_index(idx)
 stats.text="F%04d / %04d     %.3f s      Luma  %.1f      Bright  %.2f%%      Change  %.2f      Change center  %.2f, %.2f      #%s"%[idx,rows.size()-1,a.time,a.luma,a.bright_pct,a.change,a.x,a.y,a.tint]
 trace.queue_redraw()
func step(n):jump(idx+n)
func toggle():
 if rows.is_empty():return
 if idx==rows.size()-1:jump(0)
 clock=rows[idx].time
 playing=!playing
 go.text="Pause" if playing else "Play"
func _process(dt):
 if not playing:return
 clock+=dt
 var i=nearest(clock)
 if idx!=i:jump(i,false)
 if clock>=rows[-1].time:jump(rows.size()-1)
func peak(dir):
 var i=idx+dir
 while i>0 and i<rows.size()-1:
  var v=rows[i].change
  if v>3 and v>=rows[i-1].change and v>rows[i+1].change:
   jump(i)
   return
  i+=dir
 note.text="No further change peaks."
func sync_stage():
 if rows.is_empty():return
 var frame=roundi(rows[idx].time*30.)
 if frame>599:
  note.text="Outside the 600-frame stage. Trim the clip to edit this section."
  return
 ui.end=maxi(ui.end,frame)
 ui.seek(frame)
 ui.layout(1)
 close()
func dialog(save):
 var d=FileDialog.new()
 d.access=FileDialog.ACCESS_FILESYSTEM
 d.file_mode=FileDialog.FILE_MODE_SAVE_FILE if save else FileDialog.FILE_MODE_OPEN_FILE
 d.filters=PackedStringArray(["*.zip" if save else "*.json"])
 add_child(d)
 d.file_selected.connect(write_kit if save else load_reply)
 d.visibility_changed.connect(func():
  if not d.visible:d.queue_free())
 d.popup_centered(Vector2i(820,540))
func save_kit():
 if rows.is_empty():
  note.text="Import a video first."
  return
 dialog(true)
func open_reply():dialog(false)
func load_reply(path):
 clear_plan()
 var file=FileAccess.open(path,FileAccess.READ)
 if file==null or file.get_length()>65536:
  note.text="JSON exceeds 64 KB."
  return
 reply.text=FileAccess.get_file_as_string(path)
 validate()
func entry(z,name_,bytes):
 return z.start_file(name_)==OK and z.write_file(bytes)==OK and z.close_file()==OK
func write_kit(path):
 if not path.to_lower().ends_with(".zip"):path+=".zip"
 var lo=int(first.value)
 var hi=int(last.value)
 if lo>hi:
  note.text="In must not exceed Out."
  return
 var z=ZIPPacker.new()
 if z.open(path)!=OK:
  note.text="Cannot write ZIP."
  return
 var prompt="""Analyze the attached source frames and frames.json for combat VFX timing. Return JSON only, e.g. {"events":[{"frame":0,"kind":"Burst","power":1.2,"color":"ffaa44","x":0.5,"y":0.5}]}.
Optional separation/*.png are 8-bit label maps (0 background, 1 actor, 2 effect). Matching JSON contains cubic contours [x,y,inX,inY,outX,outY] on an aspect-fitted 850 by 425 canvas. Check imperfect predictions visually. Use only provided frame IDs. Limit events to %d within the first 20 s. frame is the integer SOURCE frame ID, time is seconds. kind is Burst, Ring, Flash or Trail. power 0..2, color six hex digits. Optional x,y 0..1 from top left for Burst/Ring. Trail attaches to the right hand. No scripts. Prioritize impacts. luma and change are 0..255, bright_pct counts luma above 218. x,y,tint are change-weighted estimates, not tracked objects."""%maxi(0,8-ui.layers.size())
 var ok=entry(z,"prompt.txt",prompt.to_utf8_buffer()) and entry(z,"frames.json",JSON.stringify(rows.slice(lo,hi+1)).to_utf8_buffer())
 for i in range(lo,hi+1):
  if isolation.directory!="" and not isolation.job.is_started():
   for ext in [".json",".png"]:
    var rel="%06d"%i+ext
    var src=isolation.directory+"/"+rel
    if FileAccess.file_exists(src):
     ok=ok and entry(z,"separation/"+rel,FileAccess.get_file_as_bytes(src))
  var bytes=FileAccess.get_file_as_bytes(path_at(i))
  if bytes.is_empty() or not entry(z,"frames/%06d.jpg"%i,bytes):
   ok=false
   break
 var result=z.close()
 note.text="Saved "+path.get_file()+"   •   %d captures. Share only with a trusted AI."%(hi-lo+1) if ok and result==OK else "Incomplete export. Check captures and disk space."
func clear_plan():
 pending=[]
 apply_btn.disabled=true
func number(v,lo,hi):return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(v) and v>=lo and v<=hi
func validate():
 clear_plan()
 if rows.is_empty():
  note.text="Import a clip first."
  return
 var doc=JSON.parse_string(reply.text)
 if not doc is Dictionary or not doc.get("events") is Array or doc.events.is_empty():
  note.text="Expected a JSON object with an events array."
  return
 if ui.layers.size()+doc.events.size()>8:
  note.text="Only %d free layers. Remove tracks or reduce events."%(8-ui.layers.size())
  return
 var plan=[]
 var preview=[]
 for e in doc.events:
  note.text="Invalid event %d. Check frame, kind, power, color and position."%(plan.size()+1)
  if not e is Dictionary or not number(e.get("frame"),0,rows.size()-1) or e.frame!=floor(e.frame):return
  if e.get("kind") not in ["Burst","Ring","Flash","Trail"] or not number(e.get("power",1.),0,2):return
  var a=rows[int(e.frame)]
  var t=roundi(a.time*30.)
  if t<0 or t>599:
   note.text="Event beyond the 20 s stage."
   return
  var col=e.get("color",a.tint)
  if not col is String or col.length()!=6 or not Color.html_is_valid(col):return
  var layer=ui.effect(e.kind,t)
  layer.title="AI  /  %s  F%d"%[e.kind,t]
  layer.color=col
  layer.keys.power=[[t,e.get("power",1.)]]
  if t>0:layer.keys.power.push_front([maxi(0,t-2),0])
  if t<599:layer.keys.power.append([mini(599,t+13),0])
  for k in ["x","y"]:
   if not number(e.get(k,a[k]),0,1):return
   if layer.keys.has(k):layer.keys[k]=[[0,e.get(k,a[k])]]
  plan.append(layer)
  preview.append("%s → F%d"%[e.kind,t])
 pending=plan
 note.text="Ready to add   •   "+", ".join(preview)
 apply_btn.disabled=false
func commit():
 if pending.is_empty():return
 validate()
 if pending.is_empty():return
 ui.snap()
 var track_id=ui.layers.size()
 for row in pending:
  ui.end=maxi(ui.end,int(row.keys.power[-1][0]))
  ui.layers.append(row)
 ui.select(track_id)
 ui.seek(roundi(rows[int(JSON.parse_string(reply.text).events[0].frame)].time*30.))
 clear_plan()
 ui.layout(1)
 close()
 ui.status.text="AI events applied   •   Undo to revert"
