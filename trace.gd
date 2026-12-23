extends Control
var lab
func _draw():
 draw_rect(Rect2(Vector2.ZERO,size),Color("10141e"))
 if not lab or lab.rows.is_empty():return
 var n=lab.rows.size()
 var k=size.x/maxi(1,n-1)
 for j in 2:
  var points=PackedVector2Array()
  for i in n:
   var a=lab.rows[i]
   var v=a.luma/255. if j==0 else minf(1.,a.change/90.)
   points.append(Vector2(k*i,size.y*(1.-v)))
  if n>1:draw_polyline(points,Color("75e3cd" if j==0 else "ffab72"),1.6,true)
 var x=k*lab.idx
 draw_line(Vector2(x,0),Vector2(x,size.y),Color.WHITE,2)
func _gui_input(e):
 if (e is InputEventMouseButton and e.button_index==1 and e.pressed) or (e is InputEventMouseMotion and e.button_mask&1):
  lab.jump(roundi(e.position.x/size.x*(lab.rows.size()-1)))
