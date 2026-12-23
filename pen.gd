extends Control
# Each knot stores its anchor and two absolute cubic control points in canvas pixels.
var lab
var tool=""
var drag=-1
var part=0
var cache=[]
var names=["path","mask"]
var lookup
var options=PackedVector4Array()
func setup(host):
 lab=host
 clip_contents=true
 mouse_filter=MOUSE_FILTER_IGNORE
 options.resize(8)
 lookup=ImageTexture.create_from_image(Image.create(129,16,false,Image.FORMAT_RGBAF))
 lab.mat.set_shader_parameter("curves",lookup)
func set_tool(t):
 tool=t
 drag=-1
 mouse_filter=MOUSE_FILTER_IGNORE if tool=="" else MOUSE_FILTER_STOP
 queue_redraw()
func vec(a,i=0):
 return Vector2(a[i],a[i+1])
func sample(points,closed):
 var line=PackedVector2Array()
 if points.size()<2:return line
 var count=points.size() if closed else points.size()-1
 var steps=clampi(int(128/count),4,24)
 line.append(vec(points[0]))
 for i in count:
  var a=points[i]
  var b=points[(i+1)%points.size()]
  for j in range(1,steps+1):
   line.append(vec(a).bezier_interpolate(vec(a,4),vec(b,2),vec(b),float(j)/steps))
 return line
func upload():
 var data=[]
 for a in lab.rows:
  for name_ in names:data.append(lab.eval_key(a,name_,lab.frame))
 if data==cache:return
 cache=data.duplicate(true)
 var img=Image.create(129,16,false,Image.FORMAT_RGBAF)
 options.fill(Vector4.ZERO)
 for r in data.size():
  var closed=r%2==1
  if data[r].size()<(3 if closed else 2):continue
  var pts=sample(data[r],closed)
  var total=0.
  for i in range(1,pts.size()):total+=pts[i].distance_to(pts[i-1])
  if total<.1:continue
  var dist=0.
  for i in pts.size():
   if i>0:dist+=pts[i].distance_to(pts[i-1])
   img.set_pixel(i,r,Color(pts[i].x,pts[i].y,dist/total,1.))
  options[r>>1][r%2]=pts.size()-1
 lookup.update(img)
func _draw():
 if tool=="" or lab.playing:return
 var points=lab.eval_key(lab.rows[lab.sel],tool,lab.frame)
 var c=Color("ffca74") if tool=="mask" else Color("60f8e0")
 var line=sample(points,tool=="mask" and points.size()>2)
 if line.size()>1:
  draw_polyline(line,Color("ac10121b"),3,true)
  draw_polyline(line,c,1.4,true)
 for a in points:
  var p=vec(a)
  for j in [2,4]:
   var h=vec(a,j)
   draw_line(p,h,c,1.,true)
   draw_circle(h,4,Color("101422"))
   draw_circle(h,3,c)
  draw_rect(Rect2(p-Vector2.ONE*5,Vector2.ONE*10),Color("101422"))
  draw_rect(Rect2(p-Vector2.ONE*3,Vector2.ONE*6),Color.WHITE)
func put(a,k,p):
 a[k]=p.x
 a[k+1]=p.y
func _gui_input(e):
 if tool=="" or lab.busy:return
 var row=lab.rows[lab.sel]
 if e is InputEventMouseButton:
  drag=-1
  if not e.pressed or e.button_index not in [1,2]:return
  lab.seek(round(lab.frame))
  var pts=lab.eval_key(row,tool,lab.frame).duplicate(true)
  var p=e.position
  var best=10.
  for i in pts.size():
   for k in [0,2,4]:
    var d=vec(pts[i],k).distance_to(p)
    if d<best:
     best=d
     drag=i
     part=k
  if drag>=0 and e.shift_pressed:part=4
  if e.button_index==2:
   if drag<0:return
   lab.snap()
   pts.remove_at(drag)
   drag=-1
  else:
   if drag<0 and pts.size()>=24:
    lab.msg.text="24 knots max"
    return
   lab.snap()
   if drag<0:
    drag=pts.size()
    part=4
    pts.append([p.x,p.y,p.x,p.y,p.x,p.y])
  lab.write(row,tool,pts)
  lab.render()
 elif e is InputEventMouseMotion and drag>=0:
  var pts=lab.eval_key(row,tool,lab.frame).duplicate(true)
  if drag>=pts.size():return
  var a=pts[drag]
  var p=e.position.clamp(Vector2.ZERO,size)
  var center=vec(a)
  if part==0:
   for i in [2,4]:put(a,i,vec(a,i)+p-center)
  elif not e.alt_pressed:put(a,6-part,2*center-p)
  put(a,part,p)
  lab.write(row,tool,pts)
  lab.render()
