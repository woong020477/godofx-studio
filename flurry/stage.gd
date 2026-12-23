extends SubViewportContainer
var stage=preload("res://scene.gd").new()
var layers=[]
var clock=0.
var paused=false
var rate=1.
var capture=OS.get_environment("SHOT_DIR")
var fx=OS.get_environment("MOTION_ONLY")==""
var frame=44
func _ready():
 add_child(stage)
 layers=JSON.parse_string(FileAccess.get_file_as_string("res://flurry/Afterglow.json")).layers
func _process(dt):
 if capture!="":
  if frame>67 or RenderingServer.frame_post_draw.is_connected(save):return
  clock=frame-44
  RenderingServer.frame_post_draw.connect(save,CONNECT_ONE_SHOT)
 elif not paused:clock=fmod(clock+dt*30.*rate,24.)
 var f=44+minf(23.,clock)
 var data=[]
 for l in layers:
  var a=l.duplicate()
  for k in l.keys:
   var keys=l.keys[k]
   a[k]=keys[-1][1]
   for j in range(1,keys.size()):
    var x=keys[j-1]
    var y=keys[j]
    if f<=y[0]:
     var t=clampf((f-x[0])/(y[0]-x[0]),0,1)
     a[k]=lerpf(x[1],y[1],smoothstep(0.,1.,t) if l.ease=="Smooth" else t)
     break
  if not fx and a.kind=="Trail":a.on=false
  data.append(a)
 stage.update_stage(f,data)
func save():
 stage.get_texture().get_image().save_jpg(capture+"/%03d.jpg"%frame,.99)
 frame+=1
 if frame>67:get_tree().quit()
func _unhandled_key_input(e):
 if e is InputEventKey and e.pressed:
  match e.keycode:
   KEY_SPACE:paused=!paused
   KEY_C:stage.side=!stage.side
   KEY_V:fx=!fx
   KEY_S:rate=.25 if rate==1 else 1.
   KEY_LEFT,KEY_RIGHT:
    paused=true
    clock=posmod(roundi(clock)+(1 if e.keycode==KEY_RIGHT else -1),24)
