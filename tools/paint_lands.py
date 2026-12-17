from PIL import Image,ImageDraw
import math
ink='382946';cream='fff4dc'
for i in range(4):
 im=Image.new('RGB',(480,480),'#'+['82d6eb','ffcdad','9acfc1','8dbde6'][i]);d=ImageDraw.Draw(im)
 def poly(c,*xy):d.polygon(xy,fill='#'+c,outline='#'+ink,width=6)
 def oval(x,y,r,h,c,edge=True):d.ellipse((x-r,y-h,x+r,y+h),fill='#'+c,outline='#'+ink if edge else None,width=6)
 def line(c,w,*xy):d.line(xy,fill='#'+c,width=w,joint='curve')
 oval(350,96,55,55,'fff4ac',False)
 for x,y in [(70,80),(245,143),(461,52)]:
  for j in [-1,1,0]:oval(x+38*j,y-14*(j==0),44,16+20*(j==0),cream,False)
 for x,h in [(49,170),(290,222),(485,164)]:oval(x,h+210,198,210,['91bc54','ff93a4','599b88','96d9ef'][i])
 oval(79,580,553,326,['c1de63','ffbfbd','327d79','e1f8ff'][i]);oval(478,645,550,310,['eac848','ea7aa6','265f68','99dcf4'][i]);
 if not i:
  poly('fff0c5',250,280,274,143,337,143,358,280);poly('d66343',240,154,302,92,365,154);oval(304,246,18,27,'985142')
  for j in range(4):
   a=j*math.pi/2+.42; pts=[]
   for x,y in [(0,0),(53,-6),(110,-6),(110,17),(53,13),(0,0)]:pts.extend([304+x*math.cos(a)-y*math.sin(a),166+x*math.sin(a)+y*math.cos(a)])
   poly(cream,*pts)
  oval(304,166,12,12,'f5ad37')
  for x,y in [(35,303),(113,352),(212,425),(362,382),(454,299)]:
   oval(x,y,34,84,'ffbf2b');line('fff091',9,x-10,y-58,x-16,y-14)
   for n in range(3):line('dc802b',5,x-24,y+n*19-28,x+24,y+n*19-22)
   poly('689e44',x,y+133,x-75,y-8,x-24,y+22,x,y+63,x+40,y+3,x+61,y-9)
 elif i==1:
  poly('fff0ce',159,480,287,324,210,271,241,273,377,327,303,480)
  for x,y,r in [(79,214,63),(414,250,48),(330,215,29),(5,330,46)]:
   line(ink,24,x,y,x,y+160);line(cream,12,x,y,x,y+157);oval(x,y,r,r,'ef4f88');pts=[]
   for j in range(90):pts.extend([x+math.cos(j*.16)*r*j/104,y+math.sin(j*.16)*r*j/104])
   line(cream,9,*pts)
  for x in range(24,490,74):oval(x,470,58,42,'ffdfeb')
 elif i==2:
  poly('48566a',-5,-5,158,-5,96,87,237,35,173,106,91,133,75,264,147,317,40,293,-5,351)
  for x in range(26,238,42):line('346453',11,x,0,x,45+x%77,x+12,79+x%77)
  for x,y in [(146,355),(409,294),(325,433),(21,451)]:
   oval(x,y,78,21,'83c66c');
   for j in [-1,1,0]:oval(x+21*j,y-26-9*(j==0),19,24,'ff90b8')
  for x,y in [(119,222),(350,185),(293,256),(63,385),(376,374)]:oval(x,y,7,7,'fff988',False)
 else:
  for x,y,r in [(18,144,125),(207,72,91),(401,121,124)]:
   poly('639cd7',x-r,320,x,y,x+r,320);poly(cream,x-r*.56,y+(320-y)*.56,x,y,x+r*.56,y+(320-y)*.56,x+20,y+76,x,y+113,x-22,y+74)
  for x,y in [(0,466),(85,490),(403,425),(465,480)]:
   for j in range(3):poly('cdfaff' if j==2 else '6ab6dc',x-84+j*13,y-j*65,x,y-155-j*49,x+84-j*13,y-j*65)
 im.save(f'godot/art/L0{i+1}.art','PNG')
