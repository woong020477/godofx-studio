extends RefCounted
const Solid=preload("res://solid.gd")
const LIMIT=8

static func describe(s):
 var bounds=Rect2(Vector2(s.knots[0][0],s.knots[0][1]),Vector2.ZERO)
 for pt in s.knots:bounds=bounds.expand(Vector2(pt[0],pt[1]))
 var axis=Vector2.ZERO
 for pt in s.knots:
  var d=Vector2(pt[0],pt[1])-bounds.get_center()
  axis+=Vector2(d.x*d.x-d.y*d.y,2.*d.x*d.y)
 return {"axis":axis.normalized(),"box":bounds,"center":bounds.get_center(),"area":s.area,"color":Color(s.color)}

static func cost(old,n,f):
 var gap=f-old.frame
 var predicted=old.center+old.velocity*gap
 var extent=maxf(old.box.size.length(),n.box.size.length())
 var radius=(29.+extent*.43)*sqrt(gap)
 var distance=minf(predicted.distance_to(n.center),old.center.distance_to(n.center)*1.15)
 var ratio=absf(log(maxf(.01,n.area)/maxf(.01,old.area)))
 if distance>radius or ratio>2.15:return INF
 var a=old.box.grow(4.)
 a.position+=old.velocity*.6*gap
 var b=n.box.grow(4.)
 var overlap=a.intersection(b).get_area()/minf(a.get_area(),b.get_area())
 var diff=old.color-n.color
 var tint=Vector3(diff.r,diff.g,diff.b).length()
 var shape=old.box.size.normalized().distance_to(n.box.size.normalized())
 return distance/radius+.25*ratio+.38*(1.-overlap)+.23*tint+.35*shape+.17*(gap-1)+.09*(1.-old.axis.dot(n.axis))

# Global one-to-one assignment across at most eight visible layers.
static func assign(active,descs,f):
 var states={0:[0.,[]]}
 for n in descs:
  var next={}
  var costs=[]
  for lane in LIMIT:
   costs.append(cost(active[lane],n,f) if active.has(lane) else INF)
  costs.append(1.32)
  for mask in states:
   for j in LIMIT+1:
    var bit=1<<j if j<LIMIT else 0
    if mask&bit or costs[j]==INF:continue
    var total=states[mask][0]+costs[j]
    var key=mask|bit
    if not next.has(key) or total<next[key][0]:
     next[key]=[total,states[mask][1]+[j]]
  states=next
 var best=[INF,[]]
 for state in states.values():
  if state[0]<best[0]:best=state
 return best[1]

# Split the longest cubic exactly, retaining sharp tips and concave notches.
static func normalize_path(src):
 var p=src.duplicate(true)
 var poly=PackedVector2Array()
 for v in p:poly.append(Vector2(v[0],v[1]))
 if Geometry2D.is_polygon_clockwise(poly):
  p.reverse()
  for v in p:
   v.append_array(v.slice(2,4))
   v.remove_at(2)
   v.remove_at(2)
 while p.size()<24:
  var longest=-1.
  var at=0
  for i in p.size():
   var d=Vector2(p[i][0],p[i][1]).distance_squared_to(Vector2(p[i-1][0],p[i-1][1]))
   if d>longest:
    at=i
    longest=d
  var a=p[at-1]
  var b=p[at]
  var left=(Vector2(a[0],a[1])+Vector2(a[4],a[5]))*.5
  var mid=(Vector2(a[4],a[5])+Vector2(b[2],b[3]))*.5
  var right=(Vector2(b[2],b[3])+Vector2(b[0],b[1]))*.5
  var q=(left+mid)*.5
  var r=(right+mid)*.5
  var point=(q+r)*.5
  a[4]=left.x
  a[5]=left.y
  b[2]=right.x
  b[3]=right.y
  p.insert(at,[point.x,point.y,q.x,q.y,r.x,r.y])
 return p

static func align(prev,p,delta):
 var best=INF
 var shift=0
 for j in p.size():
  var loss=0.
  for i in p.size():
   var b=p[(i+j)%p.size()]
   loss+=Vector2(prev[i][0]+delta.x,prev[i][1]+delta.y).distance_squared_to(Vector2(b[0],b[1]))
  if loss<best:
   best=loss
   shift=j
 return p.slice(shift)+p.slice(0,shift)

static func valid(p):
 var curve=Solid.curve(p)
 return curve.size()>=3 and not Geometry2D.triangulate_polygon(curve).is_empty()

static func follow(frames):
 var active={}
 var serial=0
 for f in frames.size():
  var frame=frames[f]
  for k in active.keys():
   if f-active[k].frame>2:active.erase(k)
  var descs=[]
  for s in frame.shapes:descs.append(describe(s))
  var lanes=assign(active,descs,f)
  for i in lanes.size():
   var n=descs[i]
   var s=frame.shapes[i]
   var p=normalize_path(s.knots)
   var lane=lanes[i]
   n.velocity=Vector2.ZERO
   if lane==LIMIT:
    var rank=INF
    for k in LIMIT:
     if lanes.has(k):continue
     var priority=active[k].frame+1 if active.has(k) else 0
     if priority<rank:
      lane=k
      rank=priority
    lanes[i]=lane
    serial+=1
    n.id=serial
   else:
    var old=active[lane]
    var delta=n.center-old.center
    n.id=old.id
    n.velocity=old.velocity.lerp(delta/(f-old.frame),.6)
    p=align(old.path,p,delta)
   n.frame=f
   n.path=p
   s.track=n.id
   s.lane=lane
   s.knots=p
   active[lane]=n
  frame.shapes.sort_custom(func(a,b):return a.lane<b.lane)
 # Symmetric filtering, only for persistent contours. Cap displacement to
 # 1.5 analysis pixels. Do not smooth across a new track or a manual key.
 var groups={}
 for f in frames.size():
  for s in frames[f].shapes:
   if not groups.has(s.track):groups[s.track]=[]
   groups[s.track].append([f,s,s.knots])
 for group in groups.values():
  for i in range(1,group.size()-1):
   var f=group[i][0]
   if frames[f].edited or group[i-1][0]!=f-1 or group[i+1][0]!=f+1:continue
   var path=group[i][2].duplicate(true)
   for k in path.size():
    var a=group[i-1][2][k]
    var b=path[k]
    var c=group[i+1][2][k]
    var d=Vector2((a[0]+c[0])*.5-b[0],(a[1]+c[1])*.5-b[1])
    var offset=(d*.38).limit_length(2.9)*(1.-smoothstep(10.,32.,d.length()))
    for j in [0,2,4]:
     b[j]+=offset.x
     b[j+1]+=offset.y
   if valid(path):group[i][1].knots=path
 return frames

# Only interpolate adjacent frames of a single continuing contour. Reject
# folds or collapsing shapes at high speed and retain the original key.
static func between(a,b,weight):
 if a.track!=b.track or a.knots.size()!=b.knots.size():return a
 var x=describe(a)
 var y=describe(b)
 if x.area<=0 or y.area<=0:return a
 if absf(log(x.area/y.area))>.86 or x.center.distance_to(y.center)>110.:return a
 var result=a.duplicate(true)
 for k in result.knots.size():
  for j in 6:result.knots[k][j]=lerpf(a.knots[k][j],b.knots[k][j],weight)
 var poly=Solid.curve(result.knots)
 var area=0.
 for j in poly.size():area+=poly[j-1].cross(poly[j])
 if absf(area)<1.24*minf(polygon_area(a.knots),polygon_area(b.knots)) or not valid(result.knots):return a
 result.color=Color(a.color).lerp(Color(b.color),weight).to_html(false)
 return result

static func update(dir,lo,hi):
 var frames=[]
 for i in range(lo,hi+1):
  var path=dir+"/%06d.json"%i
  if not FileAccess.file_exists(path):return false
  var frame=JSON.parse_string(FileAccess.get_file_as_string(path))
  if not frame.has("raw"):frame.raw=frame.shapes
  frame.shapes=frame.raw.duplicate(true)
  frames.append(frame)
 follow(frames)
 for f in frames.size():
  var out=FileAccess.open(dir+"/%06d.json"%(lo+f),FileAccess.WRITE)
  if not out:return false
  out.store_string(JSON.stringify(frames[f]))
  out.close()
 return true

static func polygon_area(path):
 var area=0.
 for i in path.size():
  area+=path[i-1][0]*path[i][1]-path[i-1][1]*path[i][0]
 return absf(area)*.5
