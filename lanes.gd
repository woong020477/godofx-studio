extends Control
var app
var grab=-1
var start=0
var finish=0
var anchor=0
var op=0
var key=-1
var tracks={}
func at(x):return clampi(roundi((x-235)/39.),0,29)
func text(pos,t,c):
 draw_string(ThemeDB.fallback_font,pos,t,HORIZONTAL_ALIGNMENT_LEFT,-1,14,c)
func _draw():
 var muted=Color("93a0b6")
 var full=Color("f5f7ff")
 for j in 30:
  var x=235+j*39
  draw_line(Vector2(x,28),Vector2(x,277),Color("2a303f"))
  if j%2==0:text(Vector2(x-6,18),"%02d"%j,muted)
 for i in app.rows.size():
  var a=app.rows[i]
  var y=30+30*i
  var c=Color(a.color)
  if app.sel==i:draw_rect(Rect2(0,y,1390,29),Color("2c3344"))
  text(Vector2(12,y+20),"●" if a.enabled else "○",c if a.enabled else muted)
  var title=app.kinds[int(a.kind)]
  if a.has("ids"):
   var id=int(a.ids[clampi(int(app.frame)-1,0,27)])
   title="FX #"+str(id) if id>=0 else "—"
  text(Vector2(41,y+20),"%02d   %s"%[i+1,title],full)
  text(Vector2(154,y+20),app.blends[int(a.blend)],muted)
  var x=235+a.start*39
  var w=(a.finish-a.start)*39
  draw_rect(Rect2(x,y+5,w,20),Color(c,.31 if a.enabled else .07))
  for xx in [x,x+w-3]:draw_rect(Rect2(xx,y+5,3,20),c)
  var line=PackedVector2Array()
  for j in 101:
   var u=j/100.
   line.append(Vector2(x+w*u,y+24-17*smoothstep(0.,.13,u)*(1.-smoothstep(.5,1.,u))*app.eval_key(a,"opacity",a.start+u*(a.finish-a.start))))
  draw_polyline(line,c,1.35,true)
  for k in a.tracks.get(app.channel,[]):
   var pos=Vector2(235+k[0]*39,y+15)
   draw_colored_polygon([pos+Vector2.UP*6,pos+Vector2.RIGHT*6,pos+Vector2.DOWN*6,pos+Vector2.LEFT*6],Color.WHITE if i==app.sel else c)
 var head=235+app.frame*39
 draw_line(Vector2(head,0),Vector2(head,276),Color("ff7d82"),2)
 draw_rect(Rect2(head-5,0,10,8),Color("ff7d82"))
func _gui_input(e):
 if e is InputEventMouseButton and e.button_index==1:
  grab=-1
  if not e.pressed:return
  app.playing=false
  anchor=at(e.position.x)
  var i=floori((e.position.y-30)/30)
  if i>=0 and i<app.rows.size():
   app.choose(i)
   var a=app.rows[i]
   if e.position.x<32:
    app.toggle()
    return
   if e.position.x<220:return
   key=app.find_key(a,app.channel,anchor)
   if key>=0 and abs(e.position.x-235-anchor*39)<10:
    grab=-3
    app.snap()
    app.seek(anchor)
    return
   tracks=a.tracks.duplicate(true)
   start=a.start
   finish=a.finish
   if anchor>=start and anchor<=finish:
    grab=i
    app.snap()
    op=-1 if abs(e.position.x-235-start*39)<9 else (1 if abs(e.position.x-235-finish*39)<9 else 0)
    return
  grab=-2
  app.seek(anchor)
 elif e is InputEventMouseMotion:
  var t=at(e.position.x)
  if grab==-2:app.seek(t)
  elif grab==-3:
   var arr=app.rows[app.sel].tracks[app.channel]
   t=clampi(t,int(arr[key-1][0])+1 if key>0 else 0,int(arr[key+1][0])-1 if key+1<arr.size() else 29)
   arr[key][0]=t
   app.seek(t)
  elif grab>=0:
   var a=app.rows[grab]
   if op==-1:a.start=mini(t,finish-2)
   elif op==1:a.finish=maxi(t,start+2)
   else:
    var lo=-start
    var hi=29-finish
    for arr in tracks.values():
     if arr.size():
      lo=max(lo,-arr[0][0])
      hi=min(hi,29-arr[-1][0])
    var delta=clampi(t-anchor,lo,hi)
    a.start=start+delta
    a.finish=finish+delta
    for k in tracks:
     for j in tracks[k].size():a.tracks[k][j][0]=tracks[k][j][0]+delta
   app.render()
