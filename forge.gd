extends Control
const kinds=["Silk edge","Dry brush","Bloom","Splinters","Star"]
const blends=["Over","Add","Screen"]
var rows=[]
var sel=2
var frame=10.
var playing=false
var view=0
var depth=0.
var bank=0.
var span=.62
var mesh_limits={"depth":[-.85,.85,.01],"bank":[-160.,160.,1.],"span":[.04,1.2,.01]}
var mesh_widgets=[]
var mesh_sliders={}
var driver_label
var guide_button
var grid_button
var forms=OptionButton.new()
var mesh_title
var old_controls=[]

var bend=68.
var angle=-12.
var twist=.24
var tilt=42.
var turn=18.
var ui
var output=SubViewport.new()
var mat=ShaderMaterial.new()
var arc=preload("res://arc.gd").new()
var lanes=preload("res://lanes.gd").new()
var preview=TextureRect.new()
var color
var kind
var blend
var controls={}
var values={}
var counter
var msg
var play
var history=[]
var future=[]
var busy=false
var back
var mode_buttons=[]
var params={"opacity":[0.,1.,.01],"width":[.002,.25,.001],"offset":[-.17,.17,.001],"grain":[0.,2.,.01],"seed":[0.,200.,1.]}
var globals={"bend":[12.,88.,1.],"angle":[-24.,24.,1.],"twist":[-1.,1.,.01],"tilt":[-80.,80.,1.],"turn":[-80.,80.,1.]}
func brush(k,c,w,off,op,s,e,b=1):
 return {"kind":k,"color":c,"width":w,"offset":off,"opacity":op,"grain":1.,"start":s,"finish":e,"blend":b,"seed":float(s*9+12),"enabled":true}
func preset(n):
 depth=0.
 bank=0.
 span=.62
 rows=[brush(2,"792bff",.185,-.027,.68,0,28),brush(1,"7124e7",.134,-.048,.92,0,24,0),brush(1,"cb40ff",.076,-.018,.95,2,23),brush(3,"ec88ff",.211,-.022,1.,2,29),brush(0,"ff4cc6",.013,-.118,.92,0,22),brush(0,"fff2dc",.021,.013,1.,1,21),brush(4,"fff0c7",.159,.013,1.,6,17)]
 if n==1:
  var palette=["074fe9","1b449a","00b1e5","80ffff","50efff","e0ffff","d9ffff"]
  for j in rows.size():rows[j].color=palette[j]
 if n==2:
  rows=[brush(1,"da3111",.15,-.033,.96,0,24),brush(3,"ffb91c",.218,-.03,1.,0,29),brush(0,"ff892a",.045,.002,1.,1,21),brush(0,"ffebaa",.012,.011,1.,1,18)]
 bend=[68.,52.,39.][n]
 twist=[.24,-.42,.72][n]
 angle=-12.
 frame=10.
 playing=false
 choose(2)
func setup(host):
 ui=host
 size=Vector2(1440,900)
 output.size=Vector2i(1536,768)
 output.transparent_bg=true
 output.disable_3d=true
 output.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 add_child(output)
 var plane=ColorRect.new()
 plane.size=output.size
 mat.shader=preload("res://ink.gdshader")
 plane.material=mat
 output.add_child(plane)
 add_child(arc)
 arc.setup(output.get_texture())
 arc.set_grid(false)
 mat.set_shader_parameter("ribbon_map",arc.map)
 panel(0,0,1440,900,"10121b")
 panel(0,0,1440,62,"1b1f2b")
 label("◈  GODOFX",20,16,147,22,"8ae9d6")
 label("TEXTURE LAB",158,17,170,16,"ecf2ff")
 btn("Sequencer",267,15,97,switch)
 btn("Reference",370,15,91,func():
  switch()
  ui.review.enter())
 btn("TSCN",767,15,100,dialog.bind("tscn"),"36675f")
 btn("Apply to trails",620,15,140,send_to_stage,"36675f")
 btn("Undo",467,15,70,restore.bind(false))
 btn("Redo",543,15,70,restore.bind(true))
 btn("Open",875,15,78,dialog.bind("open"))
 btn("Save as",960,15,88,dialog.bind("save"))
 btn("Mesh .tres",1056,15,113,dialog.bind("mesh"))
 btn("Flipbook",1177,15,101,dialog.bind("sheet"))
 btn("Export PNG",1286,15,134,dialog.bind("png"),"36675f")
 panel(0,70,204,476,"1b1f2b")
 label("PRESETS",17,82)
 for i in 3:btn(["Amethyst","Glacier","Solar ink"][i],15,117+i*39,173,load_preset.bind(i))
 label("ADD LAYER",17,244)
 for i in 5:btn("+   "+kinds[i],15,278+39*i,173,append.bind(i))
 btn("▲",15,490,49,shift.bind(-1))
 btn("▼",70,490,49,shift.bind(1))
 btn("Delete",125,490,63,remove)
 back=panel(214,105,850,425,"0b0c19")
 place(preview,214,105,850,425)
 preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 for i in 3:mode_buttons.append(btn(["Composite","UV strip","3D mesh"][i],214+i*119,69,112,set_view.bind(i)))
 btn("Background",930,69,134,background)
 panel(1074,70,366,476,"1b1f2b")
 kind=place(OptionButton.new(),1092,86,136,30)
 blend=place(OptionButton.new(),1236,86,112,30)
 for t in kinds:kind.add_item(t)
 for t in blends:blend.add_item(t)
 kind.item_selected.connect(assign.bind("kind"))
 blend.item_selected.connect(assign.bind("blend"))
 color=place(ColorPickerButton.new(),1357,86,61,30)
 color.edit_alpha=false
 color.popup_closed.connect(func():assign(color.color.to_html(false),"color"))
 var y=132
 for k in params.merged(globals):
  if k=="bend":
   mesh_title=label("SHAPE   /   MESH",1092,y+1)
   y+=33
  var m=params.merged(globals)[k]
  var name_label=label(k.capitalize(),1092,y,70)
  var h=place(HSlider.new(),1177,y+5,172,19)
  h.min_value=m[0]
  h.max_value=m[1]
  h.step=m[2]
  h.value_changed.connect(assign.bind(k))
  controls[k]=h
  values[k]=label("",1360,y,67,13,"98e5d8")
  if k in ["bend","angle","twist"]:old_controls.append_array([name_label,h,values[k]])
  y+=35
 setup_mesh_controls()
 panel(0,552,1440,52,"202532")
 btn("−1",15,562,55,step.bind(-1))
 play=btn("▶",78,562,59,run,"36675f")
 btn("+1",144,562,55,step.bind(1))
 counter=label("",236,565,255,16,"96e6d4")
 msg=label("Drag clips to move   •   Select a property to keyframe",791,565,643,13)
 setup_tools()
 lanes.app=self
 place(lanes,13,615,1413,282)
 preset(0)
 set_view(0)
 if OS.get_environment("GODOFX_REPAINT_FLURRY")=="1":preload("res://flurry/paint.gd").run(self)
 if OS.get_environment("BAKE_TEST")!="":preload("res://bake_check.gd").run(self)
 if OS.get_environment("RIBBON_TEST")!="":preload("res://ribbon_check.gd").run(self)
 if OS.get_environment("LAB_TEST")!="":test()
 if OS.get_environment("PEN_CHECK")!="":preload("res://verify.gd").run(self)
func place(n,x,y,w,h):
 add_child(n)
 n.position=Vector2(x,y)
 n.size=Vector2(w,h)
 return n
func panel(x,y,w,h,c):
 var p=ColorRect.new()
 p.color=Color(c)
 return place(p,x,y,w,h)
func label(t,x,y,w=178,sz=14,c="abb7ce"):
 var a=Label.new()
 a.text=t
 a.add_theme_font_size_override("font_size",sz)
 a.add_theme_color_override("font_color",Color(c))
 return place(a,x,y,w,26)
func btn(t,x,y,w,cb,c="2c3242"):
 var a=ui.button(t,x,y,w,cb,c)
 a.reparent(self,false)
 return a
func send_to_stage():
 if busy:return
 playing=false
 busy=true
 var old=view
 set_view(1)
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 var img=output.get_texture().get_image()
 set_view(old)
 busy=false
 if img.get_used_rect().size.x<5:
  msg.text="Select a visible frame before applying."
  return
 img.resize(768,384,Image.INTERPOLATE_LANCZOS)
 var found=false
 for row in ui.layers:
  if row.kind=="Trail":found=true
 if not found:
  msg.text="Add a Trail in Sequencer first."
  return
 ui.snap()
 var png=Marshalls.raw_to_base64(img.save_png_to_buffer())
 for row in ui.layers:
  if row.kind=="Trail":row.ink=png
 ui.scene.textures.clear()
 switch()
 ui.status.text="Brush applied to all trails   /   Undo to revert"
 ui.refresh()
func switch():
 playing=false
 hide()
 output.render_target_update_mode=SubViewport.UPDATE_DISABLED
 arc.render_target_update_mode=SubViewport.UPDATE_DISABLED
func resume():
 show()
 output.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 set_view(view)
func background():
 back.color=Color("5a6477") if back.color==Color("0b0c19") else Color("0b0c19")
func set_view(v):
 if v!=0:pen.set_tool("")
 for w in old_controls:w.visible=v!=2
 for w in mesh_widgets:w.visible=v==2
 mesh_title.text="PROFILE   /   3D" if v==2 else "SHAPE   /   MESH"
 view=v
 for i in 3:mode_buttons[i].modulate=Color.WHITE if i==v else Color(.68,.72,.8)
 preview.texture=arc.get_texture() if v==2 else output.get_texture()
 arc.render_target_update_mode=SubViewport.UPDATE_ALWAYS if v==2 else SubViewport.UPDATE_DISABLED
 render()
func choose(i):
 for r in rows:init_row(r)
 sel=i
 var a=rows[i]
 color.color=Color(a.color)
 kind.select(a.kind)
 blend.select(a.blend)
 for k in controls:
  controls[k].set_value_no_signal(get(k) if globals.has(k) else a[k])
  values[k].text=str(snappedf(controls[k].value,.001))
 render()
func assign(v,k):
 if busy:return
 if not sliding:snap()
 playing=false
 if globals.has(k):set(k,v)
 elif k in channels:
  frame=minf(29.,round(frame))
  pick(k)
  write(rows[sel],k,v)
 else:rows[sel][k]=v
 if values.has(k):values[k].text=str(snappedf(v,.001))
 render()
func seek(v):
 frame=clampf(v,0,29)
 playing=false
 render()
func step(n):seek(round(frame)+n)
func run():
 playing=!playing
 render()
func _input(e):
 if visible and busy and (e is InputEventMouse or e is InputEventKey):
  get_viewport().set_input_as_handled()
func _process(dt):
 if visible and playing and not busy:
  frame=fmod(frame+dt*30,30)
  render(false)
func render(rebuild=true):
 pen.upload()
 var colors=PackedVector4Array()
 var shape=PackedVector4Array()
 var timing=PackedVector4Array()
 var cuts=pen.options.duplicate()
 for i in rows.size():
  var a=rows[i]
  var c=Color(eval_key(a,"color",frame))
  colors.append(Vector4(c.r,c.g,c.b,eval_key(a,"opacity",frame) if a.enabled else 0.))
  shape.append(Vector4(a.kind,eval_key(a,"width",frame),eval_key(a,"offset",frame),eval_key(a,"grain",frame)))
  timing.append(Vector4(a.start,a.finish,a.blend,eval_key(a,"seed",frame)))
  cuts[i].z=maxf(.35,eval_key(a,"feather",frame))
  cuts[i].w=1. if a.inverse else 0.
 for pair in [["colors",colors],["shape",shape],["timing",timing],["cuts",cuts]]:
  pair[1].resize(8)
  mat.set_shader_parameter(pair[0],pair[1])
 pen.queue_redraw()
 sync_keys()
 if rebuild:
  mat.set_shader_parameter("bend",deg_to_rad(bend))
  mat.set_shader_parameter("angle",deg_to_rad(angle))
  mat.set_shader_parameter("strip",view!=0)
  mat.set_shader_parameter("twist",twist)
 update_mesh()
 mat.set_shader_parameter("contour",arc.form==9)
 mat.set_shader_parameter("frame",frame)
 counter.text="F %02d  /  29      •     30 FPS"%int(frame)
 play.text="Ⅱ" if playing else "▶"
 lanes.queue_redraw()
func state():
 var data={"form":arc.form,"version":"ink2","rows":rows.duplicate(true),"frame":frame}
 for k in globals.merged(mesh_limits):data[k]=get(k)
 return data
func snap():
 history.append(state())
 if history.size()>100:history.pop_front()
 future.clear()
func apply(data):
 playing=false
 arc.form=int(data.get("form",0))
 forms.select(arc.form)
 rows=data.rows
 for k in globals.merged(mesh_limits):set(k,data.get(k,{"depth":0.,"bank":0.,"span":.62}.get(k)))
 frame=data.frame
 choose(mini(sel,rows.size()-1))
func restore(next):
 var a=future if next else history
 var b=history if next else future
 if a.is_empty():return
 b.append(state())
 apply(a.pop_back())
func toggle():
 snap()
 rows[sel].enabled=!rows[sel].enabled
 render()
func load_preset(n):
 snap()
 if arc.form==9:
  arc.form=0
  forms.select(0)
 preset(n)
func append(i):
 if rows.size()>=8:
  msg.text="Eight layers maximum"
  return
 snap()
 rows.append(brush(i,"8ef6ff",.02 if i==0 else .135,0,.94,1,26))
 choose(rows.size()-1)
func remove():
 if rows.size()==1:return
 snap()
 rows.remove_at(sel)
 choose(mini(rows.size()-1,sel))
func shift(d):
 if sel+d<0 or sel+d>=rows.size():return
 snap()
 var r=rows.pop_at(sel)
 rows.insert(sel+d,r)
 choose(sel+d)
func dialog(action):
 if busy:return
 playing=false
 var d=FileDialog.new()
 d.access=FileDialog.ACCESS_FILESYSTEM
 d.file_mode=FileDialog.FILE_MODE_OPEN_FILE if action=="open" else FileDialog.FILE_MODE_SAVE_FILE
 d.filters=PackedStringArray(["*.tscn" if action=="tscn" else "*.json" if action in ["save","open"] else ("*.tres" if action=="mesh" else "*.png")])
 if action=="tscn":d.current_file="GodoFX.tscn"
 add_child(d)
 d.file_selected.connect(handle.bind(action))
 d.visibility_changed.connect(func():
  if not d.visible:d.queue_free())
 d.popup_centered(Vector2i(850,552))
func valid(data):
 if not data is Dictionary or data.get("version") not in ["ink1","ink2"] or not data.get("rows") is Array or data.rows.size() not in range(1,9):return false
 if typeof(data.get("form",0)) not in [TYPE_INT,TYPE_FLOAT] or int(data.get("form",0))!=data.get("form",0) or int(data.get("form",0)) not in range(arc.FORMS.size()):return false
 for k in mesh_limits:
  if data.has(k) and not check(data,{k:mesh_limits[k]}):return false
 if not check(data,globals.merged({"frame":[0.,30.]})):return false
 for a in data.rows:
  if not a is Dictionary or not a.get("enabled") is bool or not a.get("color") is String or not Color.html_is_valid(a.color):return false
  if not a.get("guide",false) is bool:return false
  if not valid_tracks(a):return false
  if not check(a,params.merged({"kind":[0,4],"blend":[0,2],"start":[0,27],"finish":[2,29]})) or a.start+2>a.finish:return false
 return true
func check(data,bounds):
 for k in bounds:
  if typeof(data.get(k)) not in [TYPE_FLOAT,TYPE_INT] or data[k]<bounds[k][0] or data[k]>bounds[k][1]:return false
  if k in ["start","finish","kind","blend"] and floor(data[k])!=data[k]:return false
 return true
func handle(path,action):
 playing=false
 var err=OK
 if action=="open":
  var data=JSON.parse_string(FileAccess.get_file_as_string(path))
  if not valid(data):
   msg.text="Invalid composition"
   return
  snap()
  apply(data)
 elif action=="save":
  var out=FileAccess.open(path,FileAccess.WRITE)
  if not out:
   msg.text="Save failed"
   return
  out.store_string(JSON.stringify(state(),"  ",false))
  out.close()
  err=out.get_error()
 elif action=="tscn":
  if not path.ends_with(".tscn"):path+=".tscn"
  err=await preload("res://scene_bake.gd").save(self,path)
  if err==ERR_INVALID_DATA:
   msg.text="No visible frames. Check layer timing, masks and opacity."
   return
 elif action=="mesh":
  update_mesh(true)
  err=ResourceSaver.save(arc.arc.mesh,path) if arc.arc.mesh else ERR_INVALID_DATA
 else:
  busy=true
  var prev=frame
  var sheet=action=="sheet"
  var result=Image.create(3072,1280,false,Image.FORMAT_RGBA8) if sheet else null
  for j in (30 if sheet else 1):
   if sheet:frame=j
   render(false)
   await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   var img=output.get_texture().get_image()
   if sheet:
    img.resize(512,256,Image.INTERPOLATE_LANCZOS)
    result.blit_rect(img,Rect2i(0,0,512,256),Vector2i(j%6*512,int(j/6)*256))
   else:result=img
  err=result.save_png(path)
  frame=prev
  render()
  busy=false
 msg.text=("OK   /   "+path.get_file()) if err==OK else error_string(err)
func test():
 for j in 5:await RenderingServer.frame_post_draw
 var p=OS.get_environment("LAB_TEST")
 get_viewport().get_texture().get_image().save_png(p+"lab.png")
 await handle(p+"slash.png","png")
 await handle(p+"slash.json","save")
 preset(1)
 await handle(p+"slash.json","open")
 print("RELOAD ",msg.text)
 set_view(2)
 await handle(p+"uv.png","png")
 await handle(p+"arc.tres","mesh")
 get_viewport().get_texture().get_image().save_png(p+"mesh.png")
 set_view(0)
 await handle(p+"sheet.png","sheet")
 print("SHEET ",msg.text)
 await send_to_stage()
 for j in 4:await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_png(p+"stage.png")
 ui.handle("user://ink-stage.json","save")
 ui.scene.textures.clear()
 ui.handle("user://ink-stage.json","open")
 print("TRAILS ",ui.scene.textures.size()," ",ui.status.text)
 get_tree().quit()
var pen=preload("res://pen.gd").new()
var channels=["opacity","width","offset","grain","seed","feather","path","mask","color"]
var channel="opacity"
var attr
var interp
var dot
var tool_buttons=[]
var invert
var feather
var sliding=false
var ease_names=["Linear","Smooth","Hold"]
func setup_tools():
 place(pen,214,105,850,425)
 pen.setup(self)
 for j in 2:tool_buttons.append(btn(["Pen","Mask"][j],574+69*j,69,65,tool.bind(pen.names[j])))
 btn("Clear",712,69,62,clear_curve)
 invert=btn("Invert",778,69,67,flip_mask)
 feather=place(SpinBox.new(),849,69,78,32)
 feather.max_value=80
 feather.step=.5
 feather.tooltip_text="Mask feather (px)"
 feather.value_changed.connect(assign.bind("feather"))
 attr=place(OptionButton.new(),425,562,130,32)
 for k in channels:attr.add_item(k.capitalize())
 attr.item_selected.connect(func(i):pick(channels[i]))
 dot=btn("+ Key",565,562,88,toggle_key,"36675f")
 interp=place(OptionButton.new(),665,562,112,32)
 for t in ease_names:interp.add_item(t)
 interp.item_selected.connect(change_mode)
 for k in params.merged(globals):
  controls[k].drag_started.connect(begin_slider.bind(k))
  controls[k].drag_ended.connect(end_slider)
func begin_slider(k):
 snap()
 sliding=true
 if k in channels:pick(k)
func end_slider(_changed):
 sliding=false
func tool(name_):
 if view!=0:set_view(0)
 playing=false
 pen.set_tool("" if pen.tool==name_ else name_)
 pick(name_)
 msg.text="Drag to draw   •   Shift: handles   •   Alt: split   •   Right click: delete"
 render()
func clear_curve():
 if pen.tool=="":
  msg.text="Select Pen or Mask before clearing."
  return
 snap()
 var a=rows[sel]
 a[pen.tool]=[]
 a.tracks.erase(pen.tool)
 render()
func flip_mask():
 snap()
 rows[sel].inverse=!rows[sel].inverse
 render()
func init_row(a):
 for k in ["path","mask"]:
  if not a.has(k):a[k]=[]
 if not a.has("tracks"):a.tracks={}
 if not a.has("modes"):a.modes={}
 if not a.has("inverse"):a.inverse=false
 if not a.has("feather"):a.feather=1.
func pick(k):
 channel=k
 attr.select(channels.find(k))
 lanes.queue_redraw()
 sync_keys()
func sync_keys():
 var a=rows[sel]
 var idx=find_key(a,channel,round(frame))
 dot.text="− Key" if idx>=0 else "+ Key"
 interp.select(ease_names.find(a.modes.get(channel,"Linear")))
 invert.modulate=Color("ffce76") if a.inverse else Color.WHITE
 for j in 2:tool_buttons[j].modulate=Color("72f7cc") if pen.tool==pen.names[j] else Color.WHITE
 for k in params:
  var v=eval_key(a,k,frame)
  controls[k].set_value_no_signal(v)
  values[k].text=str(snappedf(v,.001))
 feather.set_value_no_signal(eval_key(a,"feather",frame))
 color.color=Color(eval_key(a,"color",frame))
func change_mode(i):
 snap()
 rows[sel].modes[channel]=ease_names[i]
 render()
func find_key(a,k,t):
 var arr=a.tracks.get(k,[])
 for j in arr.size():
  if arr[j][0]==t:return j
 return -1
func toggle_key():
 seek(minf(29.,round(frame)))
 var a=rows[sel]
 var j=find_key(a,channel,frame)
 snap()
 if j<0:
  if not a.tracks.has(channel):a.tracks[channel]=[]
  write(a,channel,eval_key(a,channel,frame))
 else:
  var old=a.tracks[channel].pop_at(j)
  if a.tracks[channel].is_empty():
   a[channel]=old[1]
   a.tracks.erase(channel)
 render()
func write(a,k,v):
 if not a.tracks.has(k):
  a[k]=v
  return
 var arr=a.tracks[k]
 var j=find_key(a,k,round(frame))
 if j<0:
  arr.append([round(frame),v])
  arr.sort_custom(func(x,y):return x[0]<y[0])
 else:arr[j][1]=v
func eval_key(a,k,t):
 var arr=a.tracks.get(k,[])
 if arr.is_empty():return a[k]
 if t<=arr[0][0]:return arr[0][1]
 for i in range(1,arr.size()):
  var b=arr[i]
  if t>=b[0]:continue
  var p=arr[i-1]
  var u=(t-p[0])/float(b[0]-p[0])
  var mode=a.modes.get(k,"Linear")
  if mode=="Hold":return p[1]
  if mode=="Smooth":u=smoothstep(0.,1.,u)
  if k=="mask" and a.has("ids"):
   if b[0]-p[0]!=1 or p[0]<1 or b[0]>28 or p[1].size()<3 or b[1].size()!=p[1].size():return p[1]
   var j=int(p[0])-1
   if a.ids[j]<0 or a.ids[j]!=a.ids[j+1]:return p[1]
   if u==0.:return p[1]
   var old={"area":a.areas[j],"track":a.ids[j],"knots":p[1],"color":a.color}
   var next={"area":a.areas[j+1],"track":a.ids[j+1],"knots":b[1],"color":a.color}
   return preload("res://tracking.gd").between(old,next,u).knots
  if k=="color":return Color(p[1]).lerp(Color(b[1]),u).to_html(false)
  if k in ["path","mask"]:
   if p[1].size()!=b[1].size():return p[1]
   var pts=p[1].duplicate(true)
   for pt in pts.size():
    for n in 6:pts[pt][n]=lerpf(pts[pt][n],b[1][pt][n],u)
   return pts
  return lerpf(p[1],b[1],u)
 return arr[-1][1]
func valid_value(k,v):
 if k=="color":return v is String and Color.html_is_valid(v)
 if k in ["path","mask"]:
  if not v is Array or v.size()>24:return false
  for pt in v:
   if not pt is Array or pt.size()!=6:return false
   for n in pt:
    if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or abs(n)>100000:return false
  return true
 var b=params.get(k,[0,80])
 return typeof(v) in [TYPE_FLOAT,TYPE_INT] and v>=b[0] and v<=b[1]
func valid_tracks(a):
 init_row(a)
 if a.has("ids"):
  for field in ["ids","areas"]:
   if not a.get(field) is Array or a[field].size()!=28:return false
   for v in a[field]:
    if typeof(v) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(v) or v<(-1 if field=="ids" else 0):return false
 if not a.inverse is bool or not a.tracks is Dictionary or not a.modes is Dictionary:return false
 for k in ["path","mask","feather"]:
  if not valid_value(k,a[k]):return false
 for k in a.modes:
  if k not in channels or a.modes[k] not in ease_names:return false
 for k in a.tracks:
  if k not in channels or not a.tracks[k] is Array:return false
  var prev=-1
  for p in a.tracks[k]:
   if not p is Array or p.size()!=2 or typeof(p[0]) not in [TYPE_FLOAT,TYPE_INT]:return false
   if p[0]!=round(p[0]) or p[0]<=prev or p[0]>29 or not valid_value(k,p[1]):return false
   prev=p[0]
 return true

func pick_form(i):
 if busy:return
 snap()
 arc.form=i
 forms.select(i)
 render()
func setup_mesh_controls():
 place(forms,1092,306,150,32)
 for name_ in arc.FORMS:forms.add_item(name_)
 forms.item_selected.connect(pick_form)
 mesh_widgets.append(forms)
 var y=340
 for k in mesh_limits:
  var h=place(HSlider.new(),1177,y+5,172,19)
  var spec=mesh_limits[k]
  h.min_value=spec[0]
  h.max_value=spec[1]
  h.step=spec[2]
  h.drag_started.connect(begin_slider.bind(k))
  h.drag_ended.connect(end_slider)
  h.value_changed.connect(change_mesh.bind(k))
  var val=label("",1360,y,67,13,"98e5d8")
  mesh_widgets.append_array([label(k.capitalize(),1092,y,73),h,val])
  mesh_sliders[k]=[h,val]
  y+=35
 guide_button=btn("Use path",1250,307,97,mark_driver)
 grid_button=btn("Grid",1353,307,65,toggle_grid)
 driver_label=label("",215,525,812,13,"92dfce")
 old_controls.append(mesh_title)
 mesh_widgets.append_array([guide_button,grid_button,driver_label])
func change_mesh(v,k):
 if busy:return
 if not sliding:snap()
 set(k,v)
 render()
func toggle_grid():
 arc.set_grid(not arc.wire.visible)
 grid_button.modulate=Color("61f5dc") if arc.wire.visible else Color.WHITE
func mark_driver():
 if pen.options[sel].x==0:
  msg.text="Draw at least two distinct Pen points on this layer first."
  return
 snap()
 var enable=not rows[sel].get("guide",false)
 for a in rows:a.erase("guide")
 if enable:rows[sel].guide=true
 render()
func update_mesh(force=false):
 if view==0 and not force:return
 for k in ["bank","span"]:mesh_sliders[k][0].editable=arc.form!=9
 if arc.form==9:
  build_contour()
  return
 var idx=-1
 for i in rows.size():
  if pen.options[i].x==0:continue
  if idx<0:idx=i
  if rows[i].get("guide",false):
   idx=i
   break
 if arc.form>=4:idx=-1
 guide_button.disabled=arc.form>=4
 var knots=pen.cache[idx*2] if idx>=0 else []
 arc.driver=idx
 mat.set_shader_parameter("guide",idx)
 arc.rebuild(knots,deg_to_rad(bend),tilt,turn,depth,bank,span)
 guide_button.text="Auto" if rows[sel].get("guide",false) else "Use path"
 driver_label.text=("Guide   /   Layer %02d   •   %d knots"%[idx+1,knots.size()] if idx>=0 else "Guide   /   Default arc")+"      •      128 segments     /     %d triangles"%(256*(arc.sections-1))
 if arc.form>=4:driver_label.text=arc.FORMS[arc.form]+"    •    Radial surface    /    %d triangles    •    Tilt or Turn to inspect"%(256*(arc.sections-1))
 for k in mesh_sliders:
  mesh_sliders[k][0].set_value_no_signal(get(k))
  mesh_sliders[k][1].text=str(snappedf(get(k),.01))

func build_contour():
 guide_button.disabled=true
 mat.set_shader_parameter("guide",-1)
 arc.arc.rotation_degrees=Vector3(tilt,turn,0)
 var paths=[]
 for i in rows.size():
  if rows[i].enabled and pen.cache[2*i+1].size()>=3 and eval_key(rows[i],"opacity",frame)>0:
   paths.append(pen.cache[2*i+1])
 var key=["contour",paths,depth]
 if key!=arc.signature:
  arc.signature=key.duplicate(true)
  var grid=ImmediateMesh.new()
  grid.surface_begin(Mesh.PRIMITIVE_LINES)
  var mesh=preload("res://solid.gd").make(paths,maxf(.004,absf(depth)),grid)
  if mesh:grid.surface_end()
  arc.arc.mesh=mesh
  arc.wire.mesh=grid if mesh else null
 driver_label.text="Contour    /    %d closed paths    •    Mask for Bézier handles    •    Depth = thickness"%paths.size() if arc.arc.mesh else "No closed contours on this frame"
 for k in mesh_sliders:
  mesh_sliders[k][0].set_value_no_signal(get(k))
  mesh_sliders[k][1].text=str(snappedf(get(k),.01))
