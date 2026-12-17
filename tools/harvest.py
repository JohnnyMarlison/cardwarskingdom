"""Bake the harvest guardian. Python 3, or Blender --background --python tools/harvest.py.
Coordinates are Godot-local, relative to each existing animation joint.
"""
import json
import sys
from math import cos, sin, pi, tau
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GOLD, LIME, INK, MILK = 'ffb632', '70ba42', '361e35', 'ffefad'


class Sculpt:
    def __init__(self, detail):
        self.parts = {}
        self.detail = detail

    def loft(self, color, rings, sides=12, tilt=0):
        # Horizontal sections: height, x radius, z radius, x offset, z offset.
        vertices, faces, colors = self.parts.setdefault(self.joint, [[], [], []])
        n = sides if self.detail else max(5, sides // 2)
        for row, (y, w, d, x, z) in enumerate(rings):
            base = len(vertices)
            for j in range(n):
                a = tau*j/n
                dx = w*cos(a)
                vertices.append([round(v, 5) for v in (x+dx*cos(tilt), y+dx*sin(tilt), z+d*sin(a))])
                colors.append(color)
                if row:
                    u, v = base+j, base+(j+1)%n
                    faces.extend([(u-n, u, v), (u-n, v, v-n)])
            for j in range(1,n-1):
                if row == 0:
                    faces.append((base, base+j, base+j+1))
                if row == len(rings)-1:
                    faces.append((base,base+j+1,base+j))

    def oval(self,c,x,y,z,w,h,d,n=10):
        self.loft(c, [(y+a*h,w*b,d*b,x,z) for a,b in [(-1,.22),(-.58,.86),(.1,1),(.72,.78),(1,.21)]],n)

    def cob(self,x,y,z,r,h,lean):
        def center(t):
            return x+lean*t,y+h*t
        self.loft('d58021',[(y+h*t,r*a,r*a,x+lean*t,z) for t,a in [(0,.65),(.32,1),(.75,.84),(1,.15)]])
        rows, cols = (7,9) if self.detail else (5,6)
        for j in range(rows):
            t=(j+.5)/rows
            cx,cy=center(t)
            radius=r*(1-.88*(t-.4)**2)
            for i in range(cols):
                a=tau*(i+.12*(j%2))/cols
                color=('ff9662' if j>=rows-2 else [GOLD,'ffca41','ffe061'][(i+j*2)%3])
                self.oval(color,cx+radius*cos(a),cy,z+radius*sin(a),radius*3.5/cols,h*.55/rows,radius*3.5/cols,6)

    def build(self):
        self.joint='spine'
        self.loft('ffe46d',[(y,w,d,0,z) for y,w,d,z in [(-.55,.19,.18,.03),(-.42,.44,.34,.04),(-.13,.62,.48,0),(.17,.66,.45,0),(.39,.51,.38,0),(.53,.21,.15,0)]],24)
        for i in range(13):
            a=tau*i/13
            self.loft(['43894a',LIME,'96ce3a'][i%3],[(y,w,w*.64,r*cos(a),r*.78*sin(a)) for y,w,r in [(.06+.06*(i%2),.014,.71),(.29,.155,.55),(.43,.16,.34),(.61,.025,.12)]],8)
        for side in [-1,1]:
            self.oval('ff9f57',.35*side,-.12,.39,.103,.041,.03)
        for j in range(-5,6):
            self.oval(INK,j*.044,-.245+.003*j*j,.444-.002*j*j,.032,.018,.018,6)
        self.joint='neck'
        for s in [-1,1]:
            self.cob(.28*s,.028,0,.186,.83,.25*s)
            self.oval(INK,.38*s,.28,.22,.082,.116,.047)
            self.oval('fffde3',.38*s-.019,.329,.264,.03,.034,.014)
            self.loft(INK,[(.427,.012,.02,.29*s,.218),(.482,.033,.027,.445*s,.212)],7)
        for s in [-1,1]:
            self.joint='arm'+str(s)
            self.loft('ffcc47',[(y,w,w,x*s,z) for y,w,x,z in [(-.49,.078,.43,.2),(-.25,.088,.34,.08),(.03,.135,.14,0),(.14,.11,.09,0)]])
            self.oval('609838',.43*s,-.41,.19,.125,.092,.125)
            self.oval(GOLD,.45*s,-.54,.24,.136,.15,.14)
            for j in range(3):
                self.oval('ffde62',s*(.37+.077*j),-.59,.343,.048,.088,.061,7)
            if s==1:
                self.loft('42773c',[(-.84,.08,.08,.41,.25),(-.04,.08,.08,.58,.25)])
                self.cob(.55,-.19,.25,.19,.85,.21)
                for j in [-1,1]:
                    self.loft(LIME,[(-.26,.075,.08,.56,.25),(-.01,.128,.19,.62+j*.113,.25),(.3,.012,.01,.68+j*.27,.25)])
            self.joint='leg'+str(int(s>0))
            self.loft('ffcf50',[(y,w,w,x*s,z) for y,w,x,z in [(-.94,.074,.12,.01),(-.48,.106,.14,.075),(-.16,.126,.05,0),(.09,.11,.02,0)]])
            self.oval('5b9235',.12*s,-.83,.03,.118,.084,.119)
            self.oval('f6ac32',.13*s,-.92,.094,.152,.098,.221)
            for i in range(3):
                self.oval(MILK,.13*s+.08*(i-1),-.94,.263,.048,.045,.068,6)
        return self.parts


def bake():
    for detail in (0,1):
        parts=Sculpt(detail).build()
        count=sum(len(f) for _,f,_ in parts.values())
        assert count < (24000 if detail else 12000), count
        print('Guardian',detail,count,'triangles',len(parts),'surfaces')
        path=ROOT/'godot'/f'guardian{detail}.art'
        path.write_text(json.dumps(parts,separators=(',',':')))
    if '--blend' in sys.argv:
        import bpy
        bpy.ops.wm.read_factory_settings(use_empty=True)
        for name,(verts,faces,colors) in parts.items():
            mesh=bpy.data.meshes.new(name)
            mesh.from_pydata([(x,-z,y) for x,y,z in verts],[],faces)
            assert not mesh.validate(), name
            attr=mesh.color_attributes.new(name='Pigment',type='BYTE_COLOR',domain='POINT')
            for item,c in zip(attr.data,colors):
                item.color_srgb=tuple(x/255 for x in bytes.fromhex(c))+(1,)
            obj=bpy.data.objects.new(name,mesh)
            bpy.context.collection.objects.link(obj)
            obj.location={'neck':(0,-.04,.29),'arm1':(.34,-.06,.01),'arm-1':(-.34,-.06,.01),'leg0':(-.18,0,-.14),'leg1':(.18,0,-.14)}.get(name,(0,0,0))
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'Harvest.blend'))

if __name__=='__main__':
    bake()
