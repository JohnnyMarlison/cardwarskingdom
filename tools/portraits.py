"""Hand plotted portrait layers; coordinates in a 120 unit square."""
from pathlib import Path
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[1]/'godot/art'
ink='281e39'
cream='ffedbd'
white='fffceb'
red='af384e'
gold='ffbe41'

def shape(c,*xy):
    pts=list(zip([v*4 for v in xy[::2]],[v*4 for v in xy[1::2]]))
    d.polygon(pts,'#'+c)
    d.line(pts+[pts[0]],'#'+ink,11,joint='curve')

def oval(c,x,y,w,h,r=3):
    d.ellipse(((x-w)*4,(y-h)*4,(x+w)*4,(y+h)*4),'#'+c,'#'+ink,r*4)

def finish(key):
    im.save(root/(key+'.art'),'PNG')

for key,land,skin,coat,hair in [
 ('R1',1,'ed9555','407952','9b463a'),('R2',2,'fcb5c2','89438c','e44179'),
 ('R3',3,'baa0dc','792956','352552'),('R4',4,'84daf4','346697','dcfaff'),
 ('R5',4,'ffc697','526aba','faf2ff')]:
    im=Image.open(root/f'L0{land}.art').convert('RGBA').resize((480,480))
    d=ImageDraw.Draw(im)
    oval(hair,63,61,39,43)
    shape(coat,4,130,14,97,45,79,79,80,106,96,118,130)
    shape(gold,23,90,61,108,94,88,84,103,61,116,36,104)
    oval(skin,58,58,32,33)
    oval('ffe5be',46,52,17,15,0)
    if key=='R1':
        shape(gold,4,43,27,30,43,6,76,10,90,32,113,43,83,49,32,47)
        shape(red,28,30,86,28,91,36,23,38)
    if key=='R2':
        for x,y in [(29,37),(47,24),(68,21),(87,36)]:oval(hair,x,y,16,15)
        shape('7cf5d2',81,15,94,14,92,26,105,42,75,45,84,28)
    if key=='R3':
        shape(hair,19,55,27,19,56,10,94,24,99,62,72,32,49,47,39,35)
        shape(red,30,110,9,66,32,82,59,113,95,68,109,61,93,105,60,122)
    if key=='R4':
        shape(hair,24,64,47,69,88,61,81,91,90,97,51,121,32,95)
        shape('6ce0fe',26,41,18,13,44,29,57,3,70,27,93,11,85,39)
    if key=='R5':
        for x,y in [(28,37),(38,22),(58,24),(78,32),(90,45)]:oval(hair,x,y,15,14)
        shape(gold,36,26,30,8,48,18,58,2,68,16,82,6,77,26)
    for x in (42,68):
        oval(white,x,57,9,10,2);oval(ink,x-2,58,5,8,0);oval(white,x,54,2,2,0)
        if key=='R2':oval('ffdb77',x,57,12,12,2);oval(ink,x,57,5,6)
    oval(ink,54,76,10,5,1)
    if key=='R1':shape(hair,20,77,40,66,55,70,65,66,89,77,62,81,55,75,44,81)
    if key=='R3':shape(white,47,73,54,73,51,81)
    oval(gold,60,108,9,10);oval('46d9cf',60,107,5,6,1)
    mask=Image.new('L',im.size);ImageDraw.Draw(mask).ellipse((0,0,479,479),255);im.putalpha(mask)
    finish(key)

for key in ('C02','S03','I04','B03','B05','SP02','SP03'):
    im=Image.new('RGBA',(480,480));d=ImageDraw.Draw(im)
    if key.startswith('SP'):
        shape('73eabd' if key=='SP02' else gold,7,72,49,52,32,31,108,6,72,48,94,62,16,115,47,72)
        shape(white,54,40,62,56,82,59,62,65,56,84,50,65,32,61,49,55)
        finish(key);continue
    body={'C02':'e7ad39','S03':'ff987b','I04':'87ccec','B03':'44655a','B05':'88bc56'}[key]
    oval(body,60,98,36,20)
    for side in (-1,1):
        def part(c,*coords):shape(c,*[60+side*v if not i%2 else v for i,v in enumerate(coords)])
        if key=='I04':
            part('7167bc',12,86,36,46,59,37,51,59,59,83,42,75,34,98)
            part(body,7,41,32,6,28,58)
        if key=='C02':part('64a548',0,114,46,57,39,98,25,114)
        if key=='S03':part(red,9,38,28,13,39,12,43,24,25,53)
        if key=='B03':part('b3d556',13,46,29,7,32,30,48,21,39,60)
    oval(body,60,62,36,35)
    if key=='C02':
        shape(red,54,27,54,8,84,5,105,22,73,18,68,31)
        shape('8eaabd',20,58,28,31,60,19,91,32,99,60,63,49,56,68,49,49)
        shape(white,34,39,58,25,47,39)
    if key=='B05':
        oval('2e8157',59,30,51,13);shape('ff96c2',36,27,24,7,49,16,61,1,69,18,87,9,78,28)
    if key=='S03':
        oval(cream,60,78,29,21);oval(ink,60,72,10,7)
        shape(white,38,34,52,28,62,48,76,31,82,42,61,60)
    for x in (43,77):
        y=45 if key=='B05' else 58
        oval(gold if key=='B03' else white,x,y,12,13);oval(ink,x+2,y+1,6,9,0);oval(white,x,y-3,3,3,0)
        oval('f87d62',x,74,6,3,0)
    if key!='S03':
        oval(ink,60,82,25 if key=='B03' else 15,10)
        oval('eb6471',60,86,9,4,0)
        for x in ([42,52,66,77] if key=='B03' else [51,69]):shape(cream,x-4,74,x+4,74,x,84)
    finish(key)
