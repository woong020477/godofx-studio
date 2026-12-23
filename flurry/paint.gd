extends RefCounted
static func run(a):
 var dir=ProjectSettings.globalize_path("res://flurry/")
 for i in 3:await RenderingServer.frame_post_draw
 a.rows=[a.brush(2,"4928a8",.24,0.,.78,0,28),a.brush(1,"8451bf",.147,.004,.85,0,25),a.brush(1,"ff8d6a",.086,-.046,1.,2,23),a.brush(0,"ffffb9",.037,-.045,1.,1,24),a.brush(0,"fff9f3",.014,-.042,1.,1,22),a.brush(3,"ffba64",.202,0.,.98,1,28)]
 a.choose(0)
 a.set_view(1)
 a.seek(11)
 await a.handle(dir+"Silk.json","save")
 var tex=dir+"silk.png"
 await a.handle(tex,"png")
 var data=JSON.parse_string(FileAccess.get_file_as_string(dir+"Afterglow.json"))
 var im=Image.load_from_file(tex)
 im.resize(768,384,Image.INTERPOLATE_LANCZOS)
 for j in [2,3]:data.layers[j].ink=Marshalls.raw_to_base64(im.save_png_to_buffer())
 var file=FileAccess.open(dir+"Afterglow.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(data," ",false))
 file.close()
 a.set_view(0)
 for index in 3:
  var guide=[
   [[154,297,154,297,39,108],[342,159,238,153,494,168],[784,329,667,240,785,329]],
   [[-48,337,-48,337,190,118],[579,72,395,36,680,101],[397,270,590,166,397,270]],
   [[-23,359,-23,359,205,246],[461,272,318,260,572,281],[568,360,666,315,568,360]]
  ][index]
  for j in a.rows.size():a.rows[j].path=guide.duplicate(true)
  a.rows[0].width=.108
  a.rows[1].width=.049
  a.rows[2].width=.025
  a.rows[2].offset=-.016
  a.rows[3].width=.012
  a.rows[3].offset=-.018
  a.rows[4].width=.006
  a.rows[4].offset=-.018
  a.rows[5].width=.093
  a.rows[5].opacity=.67
  a.rows[5].offset=-.045
  a.rows[3].tracks.width=[[3,.022],[8,.009],[15,.003]]
  a.rows[4].tracks.width=[[4,.013],[10,.004]]
  a.rows[1].tracks.opacity=[[3,.76],[14,.35],[20,.21]]
  a.rows[2].tracks.opacity=[[4,1.],[15,.44]]
  a.seek(10)
  await a.handle(dir+"Cut%d.json"%index,"save")
  for j in [4,8,12,16,19,22]:
   a.seek(j)
   await a.handle(dir+"waves/c%d_%d.png"%[index,j],"png")
 print("PAINT COMPLETE")
 a.get_tree().quit()
