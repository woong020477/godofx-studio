extends RefCounted
static func click(node,p,button=1):
 var e=InputEventMouseButton.new()
 e.position=p
 e.pressed=true
 e.button_index=button
 node._gui_input(e)
static func move(node,p):
 var e=InputEventMouseMotion.new()
 e.position=p
 node._gui_input(e)
static func run(a):
 var dir=OS.get_environment("PEN_CHECK")
 for j in 4:await RenderingServer.frame_post_draw
 a.rows=[a.brush(1,"9360ff",.095,0,1.,0,29)]
 a.choose(0)
 a.tool("path")
 for p in [[70,253,181,16],[425,191,558,322],[785,127,893,-96]]:
  click(a.pen,Vector2(p[0],p[1]))
  move(a.pen,Vector2(p[2],p[3]))
 a.seek(6)
 a.toggle_key()
 a.seek(15)
 click(a.pen,Vector2(425,191))
 move(a.pen,Vector2(425,290))
 assert(a.rows[0].tracks.path.size()==2)
 a.change_mode(1)
 a.seek(10)
 a.tool("mask")
 for p in [Vector2(55,90),Vector2(526,90),Vector2(526,369),Vector2(55,369)]:click(a.pen,p)
 a.assign(12,"feather")
 a.seek(8)
 a.pick("mask")
 a.toggle_key()
 a.seek(19)
 click(a.pen,Vector2(526,90))
 move(a.pen,Vector2(798,78))
 a.pick("width")
 a.seek(5)
 a.toggle_key()
 a.seek(15)
 a.assign(.045,"width")
 assert(abs(a.eval_key(a.rows[0],"width",10)-.07)<.001)
 click(a.lanes,Vector2(820,45))
 move(a.lanes,Vector2(898,45))
 assert(a.rows[0].tracks.width[-1][0]==17)
 a.restore(false)
 assert(a.rows[0].tracks.width[-1][0]==15)
 a.seek(10)
 a.tool("path")
 await a.handle(dir+"contour.png","png")
 get_viewport_image(a,dir+"editor.png")
 a.flip_mask()
 await a.handle(dir+"inverse.png","png")
 a.flip_mask()
 a.pick("path")
 await a.handle(dir+"contour.json","save")
 a.preset(1)
 await a.handle(dir+"contour.json","open")
 assert(a.rows.size()==1)
 await a.handle(dir+"reloaded.png","png")
 await a.handle(dir+"motion.png","sheet")
 assert(FileAccess.get_file_as_bytes(dir+"contour.png")==FileAccess.get_file_as_bytes(dir+"reloaded.png"))
 assert(FileAccess.get_file_as_bytes(dir+"contour.png")!=FileAccess.get_file_as_bytes(dir+"inverse.png"))
 a.tool("mask")
 await RenderingServer.frame_post_draw
 get_viewport_image(a,dir+"mask-editor.png")
 var old=a.state()
 old.version="ink1"
 for r in old.rows:
  for k in ["path","mask","tracks","modes","inverse","feather"]:r.erase(k)
 assert(a.valid(old))
 print("PEN CHECK DONE")
 a.get_tree().quit()
static func get_viewport_image(a,path):
 a.get_viewport().get_texture().get_image().save_png(path)
