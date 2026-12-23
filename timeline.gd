extends Control
var app
var drag=""
var key=-1
var origin
const L=214.
const W=1196.
func px(f):return L+f*W/app.end
func frame(x):return clampi(roundi((x-L)*app.end/W),0,app.end)
func txt(p,t,c=Color("abb2c3"),sz=13):
 draw_string(ThemeDB.fallback_font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)
func _draw():
 if not app:return
 draw_rect(Rect2(Vector2.ZERO,size),Color("15171e"))
 var step=10 if app.end<=160 else 40
 for f in range(0,app.end+1,step):
  var x=px(f)
  draw_line(Vector2(x,26),Vector2(x,294),Color("292c36"))
  txt(Vector2(x-5,18),str(f))
 for j in app.layers.size():
  var row=app.layers[j]
  var y=28+j*32
  var c=Color(row.color)
  if j==app.sel:draw_rect(Rect2(0,y,size.x,31),Color("292e3b"))
  draw_rect(Rect2(14,y+8,3,15),c)
  txt(Vector2(28,y+21),row.title,Color.WHITE if row.on else Color.GRAY)
  txt(Vector2(174,y+21),"ON" if row.on else "OFF",c if row.on else Color.GRAY,11)
  var arr=row.keys[app.prop if j==app.sel else row.primary]
  var s=px(arr[0][0])
  var e=px(arr[-1][0])
  draw_rect(Rect2(s,y+5,maxf(2,e-s),22),Color(c,.26 if row.on else .06))
  draw_line(Vector2(s,y+5),Vector2(e,y+5),Color(c,.8))
  for k in arr:
   var a=Vector2(px(k[0]),y+16)
   draw_colored_polygon([a+Vector2.UP*5,a+Vector2.RIGHT*5,a+Vector2.DOWN*5,a+Vector2.LEFT*5],Color.WHITE if j==app.sel else c)
 var x=px(app.f)
 draw_line(Vector2(x,0),Vector2(x,300),Color("ff797d"),2)
 draw_colored_polygon([Vector2(x-6,0),Vector2(x+6,0),Vector2(x,10)],Color("ff797d"))
func _gui_input(e):
 if e is InputEventMouseButton and e.button_index==1:
  if not e.pressed:
   if drag=="key":app.inspect()
   drag=""
   return
  app.running=false
  var j=floori((e.position.y-28)/32)
  if j>=0 and j<app.layers.size():
   if app.sel!=j:app.select(j)
   if e.position.x<L:
    if e.position.x>164:app.toggle()
    return
   var arr=app.track()
   for i in arr.size():
    if abs(px(arr[i][0])-e.position.x)<7:
     key=i
     drag="key"
     app.snap()
     app.seek(arr[i][0])
     return
  drag="time"
  app.seek(frame(e.position.x))
 elif e is InputEventMouseMotion and drag!="":
  var t=frame(e.position.x)
  if drag=="key":
   var arr=app.track()
   t=clampi(t,int(arr[key-1][0])+1 if key>0 else 0,int(arr[key+1][0])-1 if key<arr.size()-1 else app.end)
   arr[key][0]=t
  app.seek(t)
