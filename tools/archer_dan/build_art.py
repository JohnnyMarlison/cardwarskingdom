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
# Archer Dan design study from the user-supplied screenshot (2026-12-20).
# The original shows a rear/three-quarter pose: no eyes or mouth are visible.
parts['quiver']=''.join([
 path('M287 342 Q269 359 271 388 L301 476 Q310 485 327 475 L321 377Z','#194d2f','#123d27',5),
 path('M280 351 Q249 311 201 300 Q223 337 272 369Z','#2d8b45','#124c2b',4),
 path('M289 352 Q258 287 224 267 Q232 314 278 366Z','#328d42','#124c2b',4),
 path('M299 352 Q283 281 257 249 Q259 310 288 365Z','#39954a','#124c2b',4),
 path('M308 360 Q304 290 282 268 Q284 321 297 367Z','#287f3e','#124c2b',4),
 path('M207 305 Q248 336 280 360 M230 274 Q264 329 289 354 M263 256 Q280 310 299 352','none','#79b96d',2.5),
 path('M264 359 Q288 348 317 357 L321 373 Q289 365 273 376Z','#185d34','#103b26',4),
 path('M278 379 L310 375 L321 460 L307 465Z','#21653a','#123d27',3),
 path('M281 389 L313 387 M287 405 L316 404','none','#7cb173',2)])
parts['leg_back']=''.join([
 path('M333 497 Q350 491 363 508 L341 578 L312 675 Q304 682 282 674 L297 593 L316 510Z','#2f8741','#17492b',5),
 path('M320 527 L307 595 L292 658','none','#62a65b',3),
 path('M283 664 L311 670 L309 691 L299 700 L277 699 L276 685Z','#23683a','#123e29',4),
 path('M280 685 Q293 680 308 686 L311 700 L298 709 L273 708 L272 699Z','#287b3d','#123e29',4),
 path('M279 690 L302 692 M278 701 L303 702','none','#73ac6a',2)])
parts['leg_front']=''.join([
 path('M372 505 Q388 491 401 502 L425 575 L452 659 Q451 670 430 677 L396 592 L371 535Z','#327f3d','#17492b',5),
 path('M393 528 L413 585 L438 656','none','#69a45b',3),
 path('M430 663 L451 655 L460 682 L453 691 L433 691Z','#206234','#123e29',4),
 path('M431 684 Q444 675 457 684 L474 693 Q480 704 467 708 L430 706Z','#287b3d','#123e29',4),
 path('M437 689 L456 689 M449 697 L469 699','none','#77b170',2)])
parts['bow_arm']=''.join([
 path('M407 348 Q423 341 439 350 L486 369 Q526 374 577 371 L598 382 L596 402 Q570 410 547 405 L482 407 L431 393Z','#2c7d3f','#13472b',5),
 path('M455 358 Q477 372 503 376 L495 397 L464 389Z','#368f48','#174b2d',3),
 path('M495 375 L554 376 L554 404 L493 400Z','#246e38','#17492b',3),
 path('M508 382 L547 383 M507 390 L548 391','none','#69a966',2),
 path('M581 377 Q589 369 600 376 L611 387 L609 402 L597 408 L584 399Z','#348a46','#164729',4)])
parts['body']=''.join([
 path('M321 337 Q339 322 371 324 Q402 324 416 343 L426 402 L408 463 L415 504 L395 528 L323 521 L312 473 L291 407 L299 361Z','#195d35','#103f28',5),
 path('M307 350 Q330 345 359 358 L348 392 Q322 383 309 372Z','#287f40','#124c2b',3),
 path('M397 345 Q410 344 419 357 L423 381 L397 389 L379 370Z','#267c3d','#124c2b',3),
 path('M312 377 Q338 389 370 382 Q398 378 420 391 L408 464 Q368 450 322 468Z','#27743a','#12492a',4),
 path('M317 397 Q341 407 363 429 L347 462 Q328 443 314 435Z','#368e45','#144e2d',3),
 path('M402 397 Q382 407 360 430 L379 457 Q398 439 413 423Z','#246b37','#144e2d',3),
 path('M337 389 Q355 406 369 428 M405 392 Q389 405 376 424','none','#6eae6b',2.5),
 # Pointed leaves radiating from the back/left shoulder; individually drawn but baked into body.
 path('M350 376 Q311 361 279 329 Q287 370 330 390Z','#369447','#155b31',4),
 path('M354 373 Q315 346 301 305 Q294 345 330 382Z','#2e8a43','#155b31',4),
 path('M358 374 Q343 336 344 303 Q325 336 337 381Z','#398f45','#155b31',4),
 path('M290 337 Q318 364 344 378 M305 314 Q321 352 345 373 M345 313 L346 371','none','#82bd73',2),
 # Sweeping crossed leaf straps are important to the reference silhouette.
 path('M301 386 Q333 378 358 388 L409 401 L399 414 Q365 404 340 406 L298 399Z','#236b38','#12472b',4),
 path('M320 426 Q355 403 409 393 L420 402 Q381 418 339 444Z','#3a9648','#14502e',4),
 path('M328 426 Q367 410 401 403','none','#80bc73',2.5),
 path('M326 460 Q365 448 408 463 L414 489 Q374 482 322 489Z','#164d30','#103a25',4),
 path('M319 480 Q364 470 412 481 L412 501 Q365 492 320 500Z','#246b38','#103e27',4),
 path('M351 477 L376 477 L376 501 L351 501Z','#388d48','#124c2d',3),
 path('M354 480 L373 480 L373 497 L354 497Z','#226b38','#1b5432',2),
 path('M337 507 Q355 514 382 509 L398 543 L372 558 L351 536Z','#1b6034','#10452a',4)])
# The reference head is an elongated ear of corn, mostly hidden by the hat and scarf;
# its visible side carries no eyes or mouth. Vary the individual curved kernels.
head=[path('M337 208 Q346 193 367 194 Q391 194 399 209 L406 311 Q397 324 367 328 Q341 325 331 313Z','#a97619','#593f14',4)]
for row in range(5):
 y=207+row*21
 for col in range(3):
  x=339+col*20+int(2*sin(row*.9+col))
  rw=18+int(1.3*sin(row+col*2)); rh=19+int(1.1*cos(row*1.8+col))
  head.append(path(f'M{x} {y+4} Q{x+2} {y} {x+rw-3} {y+1} Q{x+rw} {y+3} {x+rw} {y+6} L{x+rw-1} {y+rh-4} Q{x+rw-3} {y+rh} {x+3} {y+rh-1} Q{x} {y+rh-3} {x} {y+rh-6}Z','url(#kernel)','#b77a19',1.5))
  head.append(path(f'M{x+4} {y+5} Q{x+7} {y+3} {x+rw-5} {y+4}','none','#fff2a6',1.5))
head.append(path('M338 313 Q366 323 402 312 L403 322 Q370 336 332 322Z','#266f39','#16492c',3))
parts['head']=''.join(head)
parts['hat']=''.join([
 path('M334 208 Q334 175 337 148 Q337 124 324 115 Q329 108 344 113 Q327 98 332 89 Q342 86 355 95 Q342 82 349 78 Q362 78 381 93 Q401 111 398 149 L406 206Z','#368e46','#184e2e',5),
 path('M344 97 Q359 100 367 111 M350 116 Q361 121 369 134','none','#70b56d',2.5),
 path('M336 148 Q318 156 320 177 L333 203 L398 206 Q413 200 412 186 L401 172Z','#256c37','#16482b',4),
 path('M320 180 Q304 185 309 202 Q323 217 363 216 L407 211 Q421 206 419 196 Q404 185 395 185 Q362 195 320 180Z','#328945','#164a2c',5),
 path('M320 198 Q365 207 407 198','none','#70b269',3),
 path('M338 178 Q367 185 401 178 L404 188 Q370 196 337 188Z','#1d5b32','#17492a',3)])
parts['arm_upper']=''.join([
 path('M294 357 Q309 344 330 349 L391 361 Q402 379 389 398 L335 410 Q305 411 289 394Z','#2c8041','#134c2c',5),
 path('M302 367 Q341 368 379 380','none','#78b970',2.5),
 path('M297 380 Q318 379 336 388 L330 403 Q310 405 294 393Z','#246f39','#174c2e',3)])
parts['arm_fore']=''.join([
 path('M382 362 Q395 356 409 365 L474 367 Q490 374 490 391 Q487 404 473 407 L407 406 Q391 410 381 400Z','#266f39','#13472a',5),
 path('M398 367 Q405 383 397 402 M471 371 Q465 386 472 401','none','#6aad68',3),
 path('M415 374 L459 376 M415 382 L458 383 M414 390 L457 391','none','#64a461',2)])
parts['hand']=path('M467 374 Q479 365 491 370 L502 379 L500 394 Q495 403 482 403 L469 398Z','#318943','#144a2c',4)+path('M479 378 L495 379 M478 386 L497 386 M479 394 L494 393','none','#7cb977',2)
parts['bow']=''.join([
 path('M559 146 Q552 151 557 161 L590 209 Q616 247 614 299 L606 369 Q605 382 614 395 L625 451 Q621 486 607 515 L566 588 Q558 597 563 606 Q572 610 577 596 L622 527 Q642 493 648 453 L634 394 Q628 382 633 370 L639 299 Q640 239 609 197 L573 153 Q567 143 559 146Z','#2d8843','#1c5e34',4),
 path('M563 155 Q591 191 605 214 Q629 254 626 299 L618 372 Q615 382 622 394 L635 452 Q630 492 615 519 L569 594','none','#77b972',3),
 path('M600 365 Q612 359 627 364 L633 400 Q621 407 607 400Z','#1b5b32','#16472b',4),
 path('M605 373 L628 376 M607 382 L630 384 M609 391 L632 392','none','#8dbd7e',2)])
# Bright tapered corn-cob arrow, not a steel arrowhead; includes individual rows.
arrow=[path('M478 381 L531 381 L531 389 L478 389Z','#81a052','#31572d',2),
 path('M488 385 Q477 370 463 373 Q466 383 477 386 Q466 391 463 399 Q479 397 488 389Z','#3c974b','#17562f',3),
 path('M528 372 Q563 366 606 371 Q635 372 653 380 L670 386 L653 394 Q618 402 580 401 Q544 401 528 395 Q522 384 528 372Z','#f4c83e','#a37822',3)]
for row in range(3):
 for col in range(6):
  x=535+col*19; y=373+row*8
  arrow.append(path(f'M{x} {y+2} Q{x+5} {y} {x+15} {y+1} L{x+14} {y+7} Q{x+7} {y+8} {x} {y+7}Z','#ffe56e','#e8b631',1))
arrow.append(path('M535 378 Q590 370 642 380','none','#fff3ad',2))
parts['arrow']=''.join(arrow)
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
  if n=='leg_back': out+=f'<g transform="rotate({leg} 337 510)">{parts[n]}</g>'
  elif n=='leg_front': out+=f'<g transform="rotate({-leg} 392 510)">{parts[n]}</g>'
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
save_png(doc(pose(), '236 62 260 315'),V/'dan_head.png')
save_png(doc(pose(), '440 140 245 480'),V/'dan_bow.png')
# Transparent gameplay scale comparisons; preserve full frame, no invented card.
for size in (32,48,64,96,128,192,256,512): save_png(doc(pose()),V/f'dan_{size}.png',size,size)
# Portrait as a real alpha texture, not a generated concept crop.
save_png(doc(pose(),'236 62 260 315'),V/'portrait.png',256,256)
save_png(doc(pose(),'236 62 260 315'),V/'portrait_512.png',512,512)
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
joints=[('root',(365,500)),('head',(365,320)),('hat',(365,145)),('shoulder',(300,380)),('elbow',(386,380)),('hand',(484,385)),('leg L',(337,510)),('leg R',(392,510)),('bow',(610,380))]
skel=Image.new('RGBA',(768,768),(35,30,27,255)); base=Image.open(V/'dan_transparent.png').convert('RGBA');base.putalpha(base.getchannel('A').point(lambda a:a//2));skel.alpha_composite(base);d=ImageDraw.Draw(skel)
for a,b in [(0,1),(1,2),(0,3),(3,4),(4,5),(0,6),(0,7),(0,8)]:d.line([joints[a][1],joints[b][1]],fill='#74e1e4',width=4)
for n,(x,y) in joints:
 d.ellipse((x-6,y-6,x+6,y+6),fill='#ffe28e',outline='#432818',width=2);d.text((x+9,y-13),n,font=getfont(14),fill='white',stroke_width=1,stroke_fill='black')
skel.convert('RGB').save(V/'skeleton.png')
print('Built editable SVG layers and review renders:',OUT)
