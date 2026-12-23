extends Control
var app
var active=-1
func point(t,v):
 var bounds=app.limits[app.prop]
 return Vector2(8+t/app.end*(size.x-16),size.y-8-(v-bounds[0])/(bounds[1]-bounds[0])*(size.y-16))
func _draw():
 if not app:return
 draw_rect(Rect2(Vector2.ZERO,size),Color("101218"))
 for i in 5:draw_line(Vector2(0,i*size.y/5),Vector2(size.x,i*size.y/5),Color("282b36"))
 var row=app.layers[app.sel]
 var pts=PackedVector2Array()
 for i in 241:
  var t=i*app.end/240.
  pts.append(point(t,app.evaluate(row,app.prop,t)))
 draw_polyline(pts,Color(row.color),2,true)
 for k in app.track():draw_circle(point(k[0],k[1]),4,Color.WHITE)
 var x=point(app.f,0).x
 draw_line(Vector2(x,0),Vector2(x,size.y),Color("ff797d"))
func _gui_input(e):
 if e is InputEventMouseButton and e.button_index==1:
  active=-1
  if e.pressed:
   var a=app.track()
   for i in a.size():
    if point(a[i][0],a[i][1]).distance_to(e.position)<9:
     active=i
     app.running=false
     app.snap()
     app.seek(a[i][0])
     break
 elif e is InputEventMouseMotion and active>=0:
  var b=app.limits[app.prop]
  app.track()[active][1]=lerpf(b[1],b[0],clampf((e.position.y-8)/(size.y-16),0,1))
  app.refresh()
