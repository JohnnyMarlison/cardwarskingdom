#!/usr/bin/env python3
"""Build editable SVG parts and review renders. Requires resvg-py and Pillow.
No game data or RNG is used. The SVG groups are the authoritative art source.
"""
from pathlib import Path
from math import sin, cos, pi, acos, atan2, sqrt
from io import BytesIO
import json
import resvg_py
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT/'godot/production/archer_dan'
S = OUT/'source'; P = OUT/'parts'; V = OUT/'previews'
for d in (S,P,V): d.mkdir(parents=True,exist_ok=True)
D = '''<defs>
<linearGradient id="gold" x2=".9" y2="1"><stop stop-color="#fff39b"/><stop offset=".35" stop-color="#ffd44e"/><stop offset="1" stop-color="#bb6c16"/></linearGradient>
<linearGradient id="kernel" x2=".9" y2="1"><stop stop-color="#fff3a5"/><stop offset=".45" stop-color="#ffd356"/><stop offset="1" stop-color="#d88520"/></linearGradient>
<linearGradient id="leaf" x2=".85" y2="1"><stop stop-color="#a4c64b"/><stop offset=".5" stop-color="#568d39"/><stop offset="1" stop-color="#274c31"/></linearGradient>
<linearGradient id="leather" x2=".8" y2="1"><stop stop-color="#c58b50"/><stop offset=".5" stop-color="#8b4e29"/><stop offset="1" stop-color="#4d2b22"/></linearGradient>
<linearGradient id="steel" x2="1" y2="1"><stop stop-color="#f5e2ad"/><stop offset=".5" stop-color="#ac9b74"/><stop offset="1" stop-color="#584737"/></linearGradient>
<clipPath id="headclip"><path d="M273 207 Q279 126 365 120 Q452 123 461 212 L454 294 Q443 347 365 353 Q283 348 273 294Z"/></clipPath>
</defs>'''
def path(d,fill,stroke='#332820',w=4,extra=''):
 return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round" {extra}/>'
def ellipse(x,y,rx,ry,fill,stroke='#71421c',w=2): return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{fill}" stroke="{stroke}" stroke-width="{w}"/>'
def dots(points,color='#e8c887',r=1.8): return ''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}"/>' for x,y in points)
parts={}
# Art is authored at the common 768-square registration, so every piece retains its pivot.
parts['quiver'] = ''.join([
 path('M236 278 Q241 260 269 258 L300 280 L278 520 Q258 535 232 514 L211 298Z','url(#leather)'),
 path('M213 296 Q247 282 286 299 L281 314 Q248 300 217 312Z','#784322'),
 path('M228 322 L269 335 L259 494 L239 486Z','#6d3c25','#aa6c3c',2),
 path('M239 295 L215 206 M254 293 L244 194 M269 298 L273 212','none','#d6a55c',5),
 path('M215 216 Q198 206 194 187 Q210 190 219 201 Q220 185 232 180 Q234 201 222 218Z','url(#leaf)'),
 path('M245 205 Q229 194 229 175 Q244 181 248 193 Q254 177 266 175 Q263 196 251 210Z','url(#leaf)'),
 dots([(225+i*6,303+i*2) for i in range(8)])])
parts['leg_back']=path('M301 529 Q321 524 337 541 L330 617 L298 616Z','#567a31')+path('M294 598 Q312 590 337 601 L342 632 Q351 643 355 655 Q338 673 286 669 Q272 665 279 650 L291 631Z','url(#leather)')+path('M282 652 Q312 647 350 654 L354 661 Q326 676 285 668Z','#553021')+path('M294 612 Q315 619 337 613','none','#e1af70',2)
parts['leg_front']=path('M397 531 Q417 525 434 542 L442 616 L411 619Z','#567a31')+path('M405 602 Q423 593 445 603 L450 633 Q469 640 476 651 Q477 668 422 670 Q400 669 400 655Z','url(#leather)')+path('M406 653 Q444 650 473 654 L476 662 Q457 674 419 670Z','#553021')+path('M405 614 Q425 620 446 614','none','#e1af70',2)
parts['bow_arm']=path('M437 351 Q460 342 477 353 L572 380 Q592 384 602 379 L611 397 Q599 420 570 416 L462 398 Q440 389 437 351Z','url(#leaf)')+path('M505 372 L580 382 L573 414 L500 399Z','url(#leather)')+path('M516 378 L565 387 M513 386 L563 395 M510 394 L560 403','none','#ddb979',2)+ellipse(605,396,18,20,'url(#gold)')
parts['body']=''.join([
 path('M301 338 Q326 318 365 325 Q411 319 441 344 Q460 385 452 456 L472 536 Q433 574 365 575 Q300 573 264 535 L281 450 Q267 386 301 338Z','url(#leaf)'),
 path('M286 381 Q246 351 238 327 Q279 327 320 369 L352 450 Q309 438 286 381Z','url(#leaf)'),
 path('M441 380 Q477 350 486 329 Q454 329 412 366 L382 448 Q425 437 441 380Z','url(#leaf)'),
 path('M285 381 Q316 396 349 449 M441 381 Q415 398 383 447','none','#b8d96a',3),
 path('M365 351 Q324 373 302 418 L288 521 Q331 507 365 459 Q400 509 444 521 L426 416 Q404 373 365 351Z','#4e8135'),
 path('M365 360 Q347 427 365 522 M315 403 Q333 433 356 449 M416 405 Q395 434 374 450','none','#9fbe5b',3),
 path('M292 478 Q331 493 442 478 L445 507 Q367 524 287 505Z','url(#leather)'),
 path('M348 484 Q363 480 381 483 L382 509 Q365 512 347 509Z','url(#steel)'),
 path('M355 490 L374 490 L374 502 L355 502Z','#6b492b','#3e2b20',2),
 path('M300 391 L427 485 L417 495 L289 406Z','url(#leather)'),
 path('M308 407 L398 475','none','#e5b879',2, 'stroke-dasharray="3 7"'),
 path('M287 500 Q322 519 349 524 Q340 567 305 601 Q274 586 251 567Z','url(#leaf)'),
 path('M349 521 Q365 525 382 522 L401 587 Q372 616 347 594Z','url(#leaf)'),
 path('M382 523 Q411 518 442 500 L477 566 Q458 593 428 601 Q398 568 382 523Z','url(#leaf)'),
 path('M268 566 Q306 544 339 524 M369 526 L371 591 M465 566 Q430 542 394 524','none','#9abe55',3),
 path('M292 449 Q269 446 265 461 L267 505 Q284 517 309 507 L311 461Z','url(#leather)'),
 path('M269 462 Q289 472 307 463 L307 480 Q289 488 269 479Z','#754426'),
 ellipse(288,477,3,3,'#d3a864','#8c622d',1)])
head=[path('M273 207 Q279 126 365 120 Q452 123 461 212 L454 294 Q443 347 365 353 Q283 348 273 294Z','#b97825')]
head.append('<g clip-path="url(#headclip)">')
for row,y in enumerate(range(143,342,25)):
 for col,x in enumerate(range(273-(row%2)*13,470,26)):
  # Organic kernels vary subtly in width, height, and offset; the clipped outer
  # rows follow the curved cob rather than forming a square checkerboard.
  cx = x + 12 + 1.8 * sin(row * 1.6 + col * 2.3)
  cy = y + 12 + 1.1 * sin(col * 1.7 + row)
  edge = abs(cx - 365) / 110
  rx = (11.5 + 1.1 * sin(col * 2 + row)) * (1 - .18 * min(edge, 1))
  ry = 10.5 + 1.2 * sin(row * 2.4 + col * .8)
  head.append(ellipse(round(cx, 2), round(cy, 2), round(rx, 2), round(ry, 2), 'url(#kernel)', '#ae6e24', 2))
  head.append(f'<path d="M{cx-5:.1f} {cy-3:.1f} Q{cx-3:.1f} {cy-7:.1f} {cx+3:.1f} {cy-6:.1f}" fill="none" stroke="#fff4b0" stroke-width="2" stroke-linecap="round" opacity=".65"/>')
head.append('</g>')
head += [ellipse(337,240,13,19,'#30251f','#30251f',1),ellipse(404,240,13,19,'#30251f','#30251f',1),ellipse(333,234,4,6,'#fff7dc','#fff7dc',0),ellipse(400,234,4,6,'#fff7dc','#fff7dc',0),path('M347 277 Q367 295 389 276','none','#483023',5),path('M312 214 Q325 207 341 212 M398 212 Q413 208 423 215','none','#895321',3),ellipse(315,267,10,4,'#ed9653','#ed9653',0),ellipse(425,267,10,4,'#ed9653','#ed9653',0)]
parts['head']=''.join(head)
parts['hat']=''.join([
 path('M292 157 Q282 120 297 83 Q303 60 338 65 Q407 69 435 135 L448 159Z','url(#leaf)'),
 path('M311 110 Q314 89 321 81 M333 76 Q395 83 423 137','none','#bedb79',3),
 path('M300 137 Q367 151 432 134 L441 154 Q367 172 294 157Z','url(#leather)'),
 path('M290 146 Q243 143 226 163 Q239 196 295 195 Q377 178 447 196 Q476 199 492 181 Q463 163 437 150 Q367 165 290 146Z','url(#leaf)'),
 path('M247 169 Q282 157 322 163 M365 171 Q422 164 475 183','none','#c4dc80',3),
 path('M311 141 Q257 114 226 122 Q247 98 278 107 Q251 84 226 83 Q257 68 288 90 Q289 68 281 57 Q309 66 318 91 Q329 81 338 81 Q335 116 311 141Z','url(#leaf)'),
 path('M239 83 Q279 101 313 130 M249 121 Q278 117 302 130','none','#c3d970',2),
 path('M316 140 Q327 127 337 124 Q350 137 356 149 L342 155Z','#d3aa5d','#5c3f25',3)])
parts['arm_upper']=path('M296 349 Q313 340 331 347 L391 361 Q407 376 390 398 L332 410 Q306 412 290 392Z','url(#leaf)')+path('M303 369 Q339 365 380 375','none','#a9cf6c',3)
parts['arm_fore']=path('M383 361 Q398 355 409 364 L481 367 Q498 382 483 405 L409 406 Q396 412 384 401Z','url(#leather)')+path('M404 368 Q415 386 403 403 M473 370 Q464 387 473 402','none','#edbf80',3)+path('M423 371 L417 400 M433 372 L427 400 M443 372 L437 401','none','#e9ba7b',2)+dots([(449+i*5,376) for i in range(5)])
parts['hand']=ellipse(484,385,22,21,'url(#gold)')+path('M478 377 Q488 372 498 378 M477 385 Q489 381 498 385 M478 393 Q488 389 496 392','none','#a96e25',2)
parts['bow']=''.join([path('M575 154 Q563 166 578 190 Q615 244 615 310 Q613 345 594 379 Q612 415 610 455 Q605 517 565 575 Q554 593 564 606 Q577 609 581 588 Q629 525 640 456 Q645 415 627 379 Q646 339 641 307 Q638 236 594 183 Q590 153 575 154Z','url(#leaf)'),path('M579 165 Q578 179 589 190 Q626 251 628 310 Q627 345 609 379 Q625 417 622 455 Q616 525 569 592','none','#b8d378',4),path('M596 360 Q610 353 628 360 L629 399 Q612 405 596 398Z','#6d462c'),path('M597 366 L627 370 M598 375 L628 379 M598 384 L628 388 M597 393 L628 397','none','#e4c087',2)])
parts['arrow']=path('M484 383 L651 383 L651 389 L484 389Z','#bf9257','#543b25',2)+path('M648 378 L674 386 L648 394 L653 386Z','url(#steel)')+path('M490 385 Q476 366 460 371 L473 385 Q462 390 459 399 Q477 397 490 386Z','url(#leaf)')+path('M466 374 L485 385 L465 396','none','#d4e595',2)
# Longer legs and a slightly narrower lifted cob improve the requested tall archer silhouette.
for n in ('leg_back', 'leg_front'):
 parts[n] = f'<g transform="translate(0 -149.8) scale(1 1.28)">{parts[n]}</g>'
for n in ('head', 'hat'):
 parts[n] = f'<g transform="translate(365 -22) scale(.88 1) translate(-365 0)">{parts[n]}</g>'
ORDER=['quiver','leg_back','leg_front','bow_arm','body','head','hat','bow','arm_upper','arm_fore','arrow','hand']
def doc(body, view='0 0 768 768'):
 return f'<svg xmlns="http://www.w3.org/2000/svg" width="768" height="768" viewBox="{view}">{D}{body}</svg>'
def save_png(svg,path,w=None,h=None): path.write_bytes(resvg_py.svg_to_bytes(svg_string=svg,width=w,height=h))
# An ordinary SVG with individually named groups is editable in Inkscape and other vector editors.
source=''.join(f'<g id="{n}">{parts[n]}</g>' for n in ORDER)
(S/'archer_dan_layers.svg').write_text(doc(source),encoding='utf8')
for n in ORDER:
 (S/(n+'.svg')).write_text(doc(parts[n]),encoding='utf8')
 save_png(doc(parts[n]),P/(n+'.png'))
# Two-bone IK: upper and forearm have nominal lengths 86 and 98 at a shared shoulder.
def ik(tx,ty):
 sx,sy=300,380; a,b=86,98
 dx,dy=tx-sx,ty-sy; d=min(max(sqrt(dx*dx+dy*dy),1),a+b-.01)
 base=atan2(dy,dx); off=acos(max(-1,min(1,(a*a+d*d-b*b)/(2*a*d))))
 ang=base+off; ex=sx+a*cos(ang); ey=sy+a*sin(ang)
 return ang, atan2(ty-ey,tx-ex), ex,ey
def pose(kind='idle',t=0):
 breath=sin(t*2*pi)*2 if kind=='idle' else 0
 draw=0; flight=0; bodyangle=0; leg=0; released=False; headangle=0
 if kind=='idle': headangle=sin(t*2*pi)*2
 if kind=='attack':
  if t<.55: draw=(t/.55)*110
  elif t<.67: draw=110
  else: flight=(t-.67)*1500; released=True
  if t>=.67: draw=0
  bodyangle=-2.2*(draw/110) if not released else -3*max(0, 1-(t-.67)/.2)
 if kind=='hurt': bodyangle=-8*sin(t*pi); breath=5*sin(t*pi)
 if kind=='walk': leg=13*sin(t*2*pi); breath=-3*abs(sin(t*2*pi))
 tx=480-draw; ty=385
 # Rest grip is at x480, not the bow grip: the short string is taut even at rest.
 upper,fore,ex,ey=ik(tx,ty)
 pre=f'<g transform="translate(0 {breath}) rotate({bodyangle} 365 500)">'
 out=pre
 for n in ORDER:
  if n=='leg_back': out+=f'<g transform="rotate({leg} 317 535)">{parts[n]}</g>'
  elif n=='leg_front': out+=f'<g transform="rotate({-leg} 420 535)">{parts[n]}</g>'
  elif n in ('head', 'hat'): out+=f'<g transform="rotate({headangle} 365 330)">{parts[n]}</g>'
  elif n=='arm_upper': out+=f'<g transform="rotate({upper*180/pi} 300 380)">{parts[n]}</g>'
  elif n=='arm_fore': out+=f'<g transform="translate({ex-386} {ey-380}) rotate({fore*180/pi} 386 380)">{parts[n]}</g>'
  elif n=='hand': out+=f'<g transform="translate({tx-484} {ty-385})">{parts[n]}</g>'
  elif n=='arrow':
   arrowx = (370 if released else tx)-484+flight
   out+=f'<g transform="translate({arrowx} {ty-385})">{parts[n]}</g>'
  elif n=='bow':
   out+=parts[n]
   out+=path(f'M580 172 L{575 if released else tx} {ty} L569 592','none','#ead3a4',3)
  else: out+=parts[n]
 return out+'</g>'
(S/'archer_dan_rest.svg').write_text(doc(pose()),encoding='utf8')
save_png(doc(pose()),V/'dan_transparent.png')
save_png(doc(pose(), '245 112 245 260'),V/'dan_head.png')
save_png(doc(pose(), '440 140 245 480'),V/'dan_bow.png')
# Transparent gameplay scale comparisons; preserve full frame, no invented card.
for size in (32,48,64,96,128,192,256,512): save_png(doc(pose()),V/f'dan_{size}.png',size,size)
# Portrait as a real alpha texture, not a generated concept crop.
save_png(doc(pose(),'245 95 245 275'),V/'portrait.png',256,256)
save_png(doc(pose(),'245 95 245 275'),V/'portrait_512.png',512,512)
# Labeled review documents: real vector layers and pivots.
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
def getfont(n):
 try:return ImageFont.truetype(font,n)
 except OSError:return ImageFont.load_default()
def art(kind,t,w=384):return Image.open(BytesIO(resvg_py.svg_to_bytes(svg_string=doc(pose(kind,t)),width=w,height=w))).convert('RGBA')
for kind in ('idle','hurt','attack','walk'):
 frames=[]
 for i in range(24):
  img=art(kind,i/24,384)
  bg=Image.new('RGBA',img.size,(35,30,27,255)); bg.alpha_composite(img)
  frames.append(bg.convert('RGB'))
 frames[0].save(V/(kind+'.gif'), save_all=True, append_images=frames[1:],
                duration={'idle': 100, 'walk': 40, 'attack': 40, 'hurt': 20}[kind],
                loop=0, optimize=True)
canvas=Image.new('RGB',(4*300,3*240),'#25201d'); d=ImageDraw.Draw(canvas)
for i,n in enumerate(ORDER):
 im=Image.open(P/(n+'.png')).convert('RGBA')
 box=im.getchannel('A').getbbox()
 if box: im=im.crop(box)
 im.thumbnail((250,185))
 x=(i%4)*300+25;y=(i//4)*240+12
 canvas.paste(im,(x+(250-im.width)//2,y+(185-im.height)//2),im)
 d.text((x+5,y+192),n,font=getfont(16),fill='#f4d99a')
canvas.save(V/'parts_map.png')
scale_chart=Image.new('RGB',(840,340),'#25201d'); d=ImageDraw.Draw(scale_chart)
for i, size in enumerate((64,128,256)):
 image=Image.open(V/f'dan_{size}.png').convert('RGBA')
 x=[30,150,360][i]; y=20+(256-size)
 scale_chart.paste(image,(x,y),image)
 d.text((x,y+size+12),f'{size} px',font=getfont(17),fill='#f4d99a')
scale_chart.save(V/'size_comparison.png')
shoot=Image.new('RGB',(4*300,330),'#25201d');d=ImageDraw.Draw(shoot)
for i,t in enumerate((0,.3,.6,.8)):
 im=art('attack',t,280);shoot.paste(im,(i*300+10,0),im)
 d.text((i*300+15,290),['rest','draw','hold','release'][i],font=getfont(17),fill='#f4d99a')
shoot.save(V/'shot_sequence.png')
# A documented guide, not a claim of a Godot Skeleton2D skin mesh.
joints=[('root',(365,500)),('head',(365,320)),('hat',(365,145)),('shoulder',(300,380)),('elbow',(386,380)),('hand',(484,385)),('leg L',(317,535)),('leg R',(420,535)),('bow',(610,380))]
skel=Image.new('RGBA',(768,768),(35,30,27,255)); base=Image.open(V/'dan_transparent.png').convert('RGBA');base.putalpha(base.getchannel('A').point(lambda a:a//2));skel.alpha_composite(base);d=ImageDraw.Draw(skel)
for a,b in [(0,1),(1,2),(0,3),(3,4),(4,5),(0,6),(0,7),(0,8)]:d.line([joints[a][1],joints[b][1]],fill='#74e1e4',width=4)
for n,(x,y) in joints:
 d.ellipse((x-6,y-6,x+6,y+6),fill='#ffe28e',outline='#432818',width=2);d.text((x+9,y-13),n,font=getfont(14),fill='white',stroke_width=1,stroke_fill='black')
skel.convert('RGB').save(V/'skeleton.png')
print('Built editable SVG layers and review renders:',OUT)
