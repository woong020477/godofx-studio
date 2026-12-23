extends Control
var scene=preload("res://scene.gd").new()
var fx=preload("res://overlay.gd").new()
var ruler=preload("res://timeline.gd").new()
var graph=preload("res://graph.gd").new()
var layers=[]
var sel=2
var prop="power"
var end=120
var f=54.
var running=false
var speed=1.
var undo=[]
var redo=[]
var viewport=TextureRect.new()
var reference=TextureRect.new()
var mode=0
var folder=""
var counter
var status
var play
var title
var picker
var fields
var value
var slider
var ease
var dialog
var last_ref=-1
var limits={"power":[0.,2.],"orbit":[-180.,180.],"height":[0.,1.3],"distance":[.7,5.],"pitch":[-45.,65.],"fov":[15.,90.],"pan":[-1.,1.],"pose":[0.,336.],"width":[.1,2.],"length":[1.,14.],"x":[0.,1.],"y":[0.,1.],"radius":[10.,460.],"life":[1.,60.],"count":[2.,160.]}
func layer(kind,name_,hex,keys,left=false):
 return {"kind":kind,"title":name_,"color":hex,"keys":keys,"primary":keys.keys()[0],"on":true,"left":left,"ease":"Linear" if kind=="Motion" else "Smooth"}
func effect(kind,t):
 var keys={"power":[[t,0],[t+2,1],[t+15,0]]}
 if kind=="Trail":
  keys.length=[[0,5.]]
  keys.width=[[0,.84]]
 else:
  for k in {"x":.62,"y":.51,"life":15,"count":49,"radius":167}:
   if kind=="Flash" or (kind=="Ring" and k=="count"):continue
   keys[k]=[[0,{"x":.62,"y":.51,"life":15,"count":49,"radius":167}[k]]]
 return layer(kind,kind+"  •  "+str(layers.size()+1),"ffb96c",keys)
func demo():
 layers=[layer("Camera","Camera  /  Orbit","69bbfa",{"orbit":[[0,-45],[44,-19],[60,35],[100,60]],"height":[[0,.49]],"distance":[[0,2.2],[54,1.64],[84,2.5]],"pitch":[[0,9]],"fov":[[0,44]],"pan":[[0,0]]}),layer("Motion","Scout  /  Dual blade","9a98ff",{"pose":[[0,0],[120,120]]})]
 for j in 2:
  var a=effect("Trail",42)
  a.keys.power=[[40,0],[47,1.5],[60,1.35],[68,0]]
  a.left=j==1
  a.title="Left blade" if a.left else "Right blade"
  a.color="56dbff" if a.left else "cb83ff"
  layers.append(a)
 layers.append(effect("Burst",51))
 layers.append(effect("Ring",51))
 layers[5].color="ff837e"
func evaluate(row,k,t):
 var a=row.keys[k]
 if t<=a[0][0]:return a[0][1]
 for i in range(1,a.size()):
  var b=a[i]
  if t<b[0]:
   var prev=a[i-1]
   var u=(t-prev[0])/float(b[0]-prev[0])
   if row.ease=="Smooth":u=smoothstep(0.,1.,u)
   if row.ease=="Hold":u=0.
   return lerpf(prev[1],b[1],u)
 return a[-1][1]
func place(node,x,y,w,h):
 add_child(node)
 node.position=Vector2(x,y)
 node.size=Vector2(w,h)
 return node
func panel(x,y,w,h,c):
 var a=ColorRect.new()
 a.color=Color(c)
 return place(a,x,y,w,h)
func label(t,x,y,w=140,sz=14,c="a9b3c7"):
 var a=Label.new()
 a.text=t
 a.add_theme_font_size_override("font_size",sz)
 a.add_theme_color_override("font_color",Color(c))
 return place(a,x,y,w,26)
func button(t,x,y,w,cb,bg="292e3a"):
 var a=Button.new()
 a.text=t
 a.focus_mode=FOCUS_NONE
 for state in ["normal","hover","pressed"]:
  var style=StyleBoxFlat.new()
  style.bg_color=Color(bg).lightened(.1 if state!="normal" else 0.)
  style.set_corner_radius_all(5)
  a.add_theme_stylebox_override(state,style)
 a.pressed.connect(cb)
 return place(a,x,y,w,32)
var review=preload("res://review.gd").new()
var lab=preload("res://forge.gd").new()
func _ready():
 theme=Theme.new()
 theme.default_font_size=14
 demo()
 panel(0,0,1440,900,"101218")
 panel(0,0,1440,58,"1b1e27")
 label("◈   GODOFX",19,15,130,22,"8be9db")
 label("STUDIO",151,16,310,15,"ebedf5")
 button("Undo",750,13,70,history.bind(false))
 button("Redo",826,13,70,history.bind(true))
 button("Import video",915,13,117,file.bind("video"))
 button("Open",1040,13,78,file.bind("open"))
 button("Save as",1126,13,90,file.bind("save"),"365e62")
 button("Export PNG",1224,13,119,file.bind("png"))
 button("Reset",1352,13,72,reset_demo)
 panel(0,66,202,478,"1b1e27")
 label("LAYER LIBRARY",18,80)
 label("Add at playhead",18,108,165,13,"818ca5")
 for j in 4:
  var kind=["Trail","Burst","Ring","Flash"][j]
  button("+   "+kind,14,145+40*j,173,insert.bind(kind))
 label("STACK",18,320)
 button("Mute / Enable",14,354,173,toggle)
 button("Move up",14,394,84,shift.bind(-1))
 button("Down",103,394,84,shift.bind(1))
 button("Remove layer",14,434,173,remove_layer)
 button("Switch hand",14,474,173,flip)
 add_child(scene)
 for a in [viewport,reference]:
  a.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  a.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 viewport.texture=scene.get_texture()
 place(viewport,210,66,850,478)
 place(fx,210,66,850,478)
 place(reference,210,66,850,478)
 reference.hide()
 panel(1068,66,372,478,"1b1e27")
 label("INSPECTOR",1086,77)
 title=label("",1086,109,256,19,"fbfbff")
 picker=place(ColorPickerButton.new(),1354,108,66,30)
 picker.edit_alpha=false
 picker.popup_closed.connect(recolor)
 fields=place(OptionButton.new(),1086,154,160,34)
 fields.item_selected.connect(change_prop)
 value=place(SpinBox.new(),1255,154,165,34)
 value.value_changed.connect(edit)
 slider=place(HSlider.new(),1086,202,334,28)
 slider.value_changed.connect(edit)
 button("+ Key",1086,241,86,add_key)
 button("− Key",1181,241,86,drop_key)
 ease=place(OptionButton.new(),1275,241,145,32)
 for s in ["Linear","Smooth","Hold"]:ease.add_item(s)
 ease.item_selected.connect(change_ease)
 label("VALUE CURVE",1086,287)
 graph.app=self
 place(graph,1086,319,334,153)
 label("Drag nodes vertically to edit values",1086,483,340,13)
 panel(0,550,1440,49,"20242f")
 button("|◀",14,558,46,seek.bind(0))
 button("−1",67,558,44,step.bind(-1))
 play=button("▶",118,558,58,transport,"346967")
 button("+1",183,558,44,step.bind(1))
 counter=label("",244,561,183,16,"a6f5e5")
 for j in 3:button(["¼×","½×","1×"][j],422+j*53,558,47,set_speed.bind([.25,.5,1.][j]))
 for j in 3:button(["Stage","Split","Overlay"][j],601+90*j,558,84,layout.bind(j))
 status=label("30 fps    •    Space to play",892,560,535,13)
 ruler.app=self
 place(ruler,0,600,1440,300)
 select(2)
 button("Reference Lab",318,13,141,review.enter,"36675f")
 button("Full Cut",465,13,110,open_cut,"674166")
 button("Texture Lab",581,13,145,open_lab,"36675f")
 add_child(lab)
 lab.setup(self)
 add_child(review)
 review.setup(self)
 var args=OS.get_cmdline_user_args()
 if args.size()==2 and args[0]=="--godofx-job":
  preload("res://harness/job.gd").run(self,args[1])
  return
 if OS.get_environment("GODOFX_ISO_TEST")!="":preload("res://isolation_check.gd").run(self)
 if OS.get_environment("GODOFX_REVIEW_TEST")!="":preload("res://review_check.gd").run(self)

 if OS.get_environment("GODOFX_TEST")!="":lab.switch()
 if OS.get_environment("GODOFX_TEST")!="":test()
 if OS.get_environment("CHECK_CUT")!="":
  lab.switch()
  open_cut()
 if OS.get_environment("CHECK_SEQ")!="":
  lab.switch()
  handle("res://flurry/Afterglow.json","open")
  print("Afterglow ",status.text)
  for i in 6:await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(OS.get_environment("CHECK_SEQ"))
  get_tree().quit()
var preview:Control
func open_cut():
 if is_instance_valid(preview):return
 running=false
 preview=ColorRect.new()
 preview.color=Color("10121b")
 add_child(preview)
 preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var playback=preload("res://sequence/full.tscn").instantiate()
 preview.add_child(playback)
 playback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var action=playback.get_node("Frame/Playback/Action")
 var close=button("Back   Esc",1296,6,126,close_cut)
 close.reparent(preview)
 var info=label("AFTERGLOW      /      Space   Pause      ·      ← →   Step      ·      S   Speed      ·      V   FX      ·      R   Restart",20,9,970)
 info.reparent(preview)
 var counter=label("",1120,9,172,14,"8be9db")
 counter.reparent(preview)
 action.frame_changed.connect(func(n):counter.text="F%03d   /   471"%n)
 if OS.get_environment("CHECK_CUT")!="":
  for i in 10:await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(OS.get_environment("CHECK_CUT"))
  close_cut()
  get_tree().quit()
func close_cut():
 if is_instance_valid(preview):
  preview.queue_free()
  preview=null
func open_lab():
 running=false
 lab.resume()
func set_speed(v):
 speed=v
 status.text="Playback  × "+str(speed)
func seek(t):
 running=false
 f=clampf(t,0,end)
 refresh()
func transport():
 running=!running
 refresh()
func step(n):seek(round(f)+n)
func _process(dt):
 if running and layers[0].get("scene_id","")=="afterglow":
  f=44.+fposmod(f-44.+dt*30.*speed,24.)
  refresh()
 elif running:
  f=fmod(f+dt*30.*speed,end+1)
  refresh()
func _unhandled_key_input(e):
 if review.visible:
  if e is InputEventKey and e.pressed:
   match e.keycode:
    KEY_LEFT:review.step(-1)
    KEY_RIGHT:review.step(1)
    KEY_SPACE:review.toggle()
    KEY_ESCAPE:review.close()
  return
 if is_instance_valid(preview):
  if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:close_cut()
  return
 if lab.visible:
  if e is InputEventKey and e.pressed and not lab.busy:
   match e.keycode:
    KEY_SPACE:lab.run()
    KEY_LEFT:lab.step(-1)
    KEY_RIGHT:lab.step(1)
    KEY_Z:
     if e.is_command_or_control_pressed():lab.restore(e.shift_pressed)
  return
 if e is InputEventKey and e.pressed:
  match e.keycode:
   KEY_SPACE:transport()
   KEY_LEFT:step(-1)
   KEY_RIGHT:step(1)
   KEY_Z:
    if e.is_command_or_control_pressed():history(e.shift_pressed)
func track():return layers[sel].keys[prop]
func select(j):
 sel=j
 prop=layers[sel].primary
 inspect()
func inspect():
 var row=layers[sel]
 title.text=row.title
 picker.color=Color(row.color)
 picker.disabled=sel<2
 ease.select(["Linear","Smooth","Hold"].find(row.ease))
 fields.clear()
 for k in row.keys:fields.add_item(k.capitalize())
 fields.select(row.keys.keys().find(prop))
 for widget in [value,slider]:
  widget.set_block_signals(true)
  widget.min_value=limits[prop][0]
  widget.max_value=limits[prop][1]
  widget.step=.001 if widget.max_value<=5 else .1
  widget.set_block_signals(false)
 refresh()
func refresh():
 var rows=[]
 for a in layers:
  var b=a.duplicate()
  for k in a.keys:b[k]=evaluate(a,k,f)
  rows.append(b)
 scene.update_stage(f,rows)
 fx.refresh(scene,rows,f)
 for widget in [slider,value]:widget.set_value_no_signal(rows[sel][prop])
 counter.text="F %03d   /   %03d"%[int(f),end]
 play.text="Ⅱ" if running else "▶"
 ruler.queue_redraw()
 graph.queue_redraw()
 if mode!=0 and last_ref!=int(f):
  last_ref=int(f)
  reference.texture=review.image_at(review.nearest(last_ref/30.)) if review.rows.size() and last_ref<=roundi(review.rows[-1].time*30.) else null
func change_prop(i):
 prop=layers[sel].keys.keys()[i]
 inspect()
func change_ease(i):
 snap()
 layers[sel].ease=ease.get_item_text(i)
 refresh()
func snap():
 undo.append(layers.duplicate(true))
 if undo.size()>150:undo.pop_front()
 redo.clear()
func history(forward):
 var a=redo if forward else undo
 if a.is_empty():return
 var b=undo if forward else redo
 b.append(layers.duplicate(true))
 layers=a.pop_back()
 select(mini(sel,layers.size()-1))
func edit(v):
 running=false
 f=round(f)
 snap()
 var a=track()
 for k in a:
  if k[0]==f:
   k[1]=v
   refresh()
   return
 a.append([f,v])
 a.sort_custom(func(x,y):return x[0]<y[0])
 refresh()
func add_key():edit(evaluate(layers[sel],prop,round(f)))
func drop_key():
 if track().size()<2:return
 for k in track():
  if k[0]==round(f):
   snap()
   track().erase(k)
   refresh()
   return
func insert(kind):
 if layers.size()>=8 or f>end-15:
  status.text="Eight layers maximum. Leave 15 frames after insertion."
  return
 snap()
 layers.append(effect(kind,roundi(f)))
 select(layers.size()-1)
func reset_demo():
 snap()
 demo()
 select(2)
 seek(54)
func shift(i):
 if sel<2 or sel+i<2 or sel+i>=layers.size():return
 snap()
 layers.insert(sel+i,layers.pop_at(sel))
 select(sel+i)
func remove_layer():
 if sel<2:return
 snap()
 layers.remove_at(sel)
 select(sel-1)
func toggle():
 if sel==0:return
 snap()
 layers[sel].on=!layers[sel].on
 refresh()
func flip():
 if layers[sel].kind!="Trail":return
 snap()
 layers[sel].left=!layers[sel].left
 layers[sel].title="Left blade" if layers[sel].left else "Right blade"
 inspect()
func recolor():
 if picker.color==Color(layers[sel].color):return
 snap()
 layers[sel].color=picker.color.to_html(false)
 refresh()
func layout(i):
 if i!=0 and folder=="":
  status.text="Import a local video first."
  return
 mode=i
 reference.visible=i!=0
 reference.modulate.a=.46 if i==2 else 1.
 reference.position=Vector2(210,185.5) if i==1 else Vector2(210,66)
 reference.size=Vector2(425,239) if i==1 else Vector2(850,478)
 viewport.position=Vector2(635,185.5) if i==1 else Vector2(210,66)
 viewport.size=reference.size
 fx.position=viewport.position
 fx.scale=Vector2.ONE*(.5 if i==1 else 1.)
 last_ref=-1
 refresh()
func file(action):
 running=false
 dialog=FileDialog.new()
 dialog.access=FileDialog.ACCESS_FILESYSTEM
 dialog.file_mode=FileDialog.FILE_MODE_SAVE_FILE if action in ["save","png"] else FileDialog.FILE_MODE_OPEN_FILE
 dialog.filters=PackedStringArray(["*.mp4,*.mov,*.mkv,*.webm"] if action=="video" else (["*.png"] if action=="png" else ["*.json"]))
 add_child(dialog)
 dialog.file_selected.connect(handle.bind(action))
 dialog.visibility_changed.connect(func():
  if not dialog.visible:dialog.queue_free())
 dialog.popup_centered(Vector2i(840,550))
func valid(data):
 if not data is Dictionary or data.get("version")!=1 or not data.get("layers") is Array:return false
 var arr=data.layers
 if arr.size()<2 or arr.size()>8:return false
 for i in arr.size():
  var a=arr[i]
  if not a is Dictionary or not a.get("ink","") is String or not a.get("keys") is Dictionary or not a.get("title") is String or not a.get("color") is String:return false
  if not a.get("on") is bool or not a.get("left") is bool or a.get("ease") not in ["Linear","Smooth","Hold"]:return false
  if i<2 and a.get("kind")!=["Camera","Motion"][i]:return false
  if i>=2 and a.get("kind") not in ["Trail","Ring","Flash","Burst"]:return false
  var expected=layers[i].keys if i<2 else effect(a.kind,0).keys
  if not a.keys.has_all(expected.keys()) or not a.keys.has(a.get("primary")):return false
  for k in a.keys:
   if not limits.has(k) or not a.keys[k] is Array or a.keys[k].is_empty():return false
   var prev=-1
   for p in a.keys[k]:
    if not p is Array or p.size()!=2 or typeof(p[0]) not in [TYPE_FLOAT,TYPE_INT] or typeof(p[1]) not in [TYPE_FLOAT,TYPE_INT]:return false
    if p[0]<=prev or p[0]>599 or p[0]!=floor(p[0]) or p[1]<limits[k][0] or p[1]>limits[k][1]:return false
    prev=p[0]
 return true
func handle(path,action):
 if action=="video":
  await review.scan(path)
 elif action=="save":
  var out=FileAccess.open(path,FileAccess.WRITE)
  if not out:
   status.text="Save failed"
   return
  out.store_string(JSON.stringify({"version":1,"end":end,"f":f,"layers":layers},"  ",false))
  out.close()
  status.text="Saved   /   "+path.get_file()
 elif action=="open":
  var data=JSON.parse_string(FileAccess.get_file_as_string(path))
  if not valid(data) or typeof(data.get("end")) not in [TYPE_INT,TYPE_FLOAT] or typeof(data.get("f")) not in [TYPE_INT,TYPE_FLOAT]:
   status.text="Invalid GodoFX project"
   return
  layers=data.layers
  end=clampi(int(data.end),120,599)
  undo.clear()
  redo.clear()
  select(0)
  seek(data.f)
  status.text="Loaded   /   "+path.get_file()
 elif action=="png":
  var before=mode
  layout(0)
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  var img=get_viewport().get_texture().get_image()
  var rect=get_viewport().get_final_transform()*Rect2(210,66,850,478)
  var err=img.get_region(Rect2i(rect)).save_png(path)
  layout(before)
  status.text="PNG saved" if err==OK else "PNG failed"
func test():
 for i in 4:await RenderingServer.frame_post_draw
 edit(.66)
 assert(track().size()==5)
 history(false)
 assert(track().size()==4)
 history(true)
 assert(track().size()==5)
 drop_key()
 insert("Flash")
 remove_layer()
 select(2)
 handle("user://godofx.json","save")
 handle("user://godofx.json","open")
 assert(undo.is_empty())
 select(2)
 await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_png("user://godofx.png")
 await handle("user://godofx-frame.png","png")
 await handle(OS.get_environment("GODOFX_TEST"),"video")
 await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_png("user://godofx-split.png")
 print("GODOFX OK ",end)
 get_tree().quit()
