#!/usr/bin/env python3
"""Build clean SVG geometry; Material templates adapted from Google's MaterialShapes.java.

Template data: Copyright 2024 The Android Open Source Project, Apache-2.0.
https://github.com/material-components/material-components-android/blob/master/lib/java/com/google/android/material/shape/MaterialShapes.java
Circular corner fillets are implemented here analytically. Android corner smoothing
is approximated by these tangent-continuous circular fillets, not raster tracing.
"""
import math
from pathlib import Path
import xml.etree.ElementTree as ET

TAU = math.tau
OUT = Path(__file__).parent

def fmt(p): return f'{p[0]:.6f} {p[1]:.6f}'
def add(a,b): return (a[0]+b[0],a[1]+b[1])
def sub(a,b): return (a[0]-b[0],a[1]-b[1])
def mul(a,s): return (a[0]*s,a[1]*s)
def norm(a): return math.hypot(*a)
def unit(a): return mul(a,1/norm(a))
def polar(r,a): return (r*math.cos(a),r*math.sin(a))

def template(vertices,repeats,mirror=False,rotation=0):
    radial=[(math.atan2(y-.5,x-.5),math.hypot(x-.5,y-.5),r) for x,y,r in vertices]
    points=[]; radii=[]; span=TAU/repeats/(2 if mirror else 1)
    for i in range(repeats*(2 if mirror else 1)):
        reverse=mirror and i%2==1
        indices=reversed(range(len(radial))) if reverse else range(len(radial))
        for j in indices:
            if reverse and j==0: continue
            a,r,rounding=radial[j]
            angle=span*i+(span-a+2*radial[0][0] if reverse else a)+math.radians(rotation)
            points.append(polar(r,angle)); radii.append(rounding)
    return points,radii

def regular(n,radius=1,rotation=-90,rounding=.2):
    return [polar(radius,math.radians(rotation)+i*TAU/n) for i in range(n)],[rounding]*n

def star(n,inner,rounding,rotation=-90):
    return [polar(1 if i%2==0 else inner,math.radians(rotation)+i*math.pi/n) for i in range(2*n)],[rounding]*(2*n)

def rounded(points,radii):
    count=len(points); cuts=[]; tangents=[]
    for i,p in enumerate(points):
        a=unit(sub(points[i-1],p));b=unit(sub(points[(i+1)%count],p))
        theta=math.acos(max(-1,min(1,a[0]*b[0]+a[1]*b[1])))
        tangent=math.tan(theta/2); tangents.append(tangent)
        cuts.append(radii[i]/tangent if tangent>1e-9 else 0)
    # Respect both neighbours on each edge; never cross fillet tangencies.
    factors=[1.0]*count
    for i,p in enumerate(points):
        j=(i+1)%count;total=cuts[i]+cuts[j]
        factor=min(1,norm(sub(points[j],p))/total) if total else 1
        factors[i]=min(factors[i],factor);factors[j]=min(factors[j],factor)
    cuts=[c*f for c,f in zip(cuts,factors)]
    curves=[]; samples=[]
    for i,p in enumerate(points):
        u=unit(sub(points[i-1],p));v=unit(sub(points[(i+1)%count],p))
        start=add(p,mul(u,cuts[i]));end=add(p,mul(v,cuts[i]))
        radius=cuts[i]*tangents[i]
        if radius<1e-8 or norm(add(u,v))<1e-8:
            curves.append((start,[]));samples.append(start);continue
        bisector=unit(add(u,v));half=math.atan(tangents[i])
        center=add(p,mul(bisector,radius/math.sin(half)))
        a=math.atan2(start[1]-center[1],start[0]-center[0]);b=math.atan2(end[1]-center[1],end[0]-center[0])
        sweep=(b-a+math.pi)%TAU-math.pi
        parts=max(1,math.ceil(abs(sweep)/(math.pi/2)));step=sweep/parts;segments=[]
        for j in range(parts):
            t=a+j*step;next_t=t+step;k=4/3*math.tan(step/4)
            pa=add(center,polar(radius,t));pb=add(center,polar(radius,next_t))
            c1=add(pa,mul((-math.sin(t),math.cos(t)),k*radius))
            c2=sub(pb,mul((-math.sin(next_t),math.cos(next_t)),k*radius))
            segments.append((c1,c2,pb))
        for j in range(65):samples.append(add(center,polar(radius,a+sweep*j/64)))
        curves.append((start,segments))
    xmin=min(p[0] for p in samples);xmax=max(p[0] for p in samples)
    ymin=min(p[1] for p in samples);ymax=max(p[1] for p in samples)
    scale=84/max(xmax-xmin,ymax-ymin)
    # Preserve the construction centre for radial symmetry, rather than recentering odd lobes.
    max_extent=max(abs(xmin),abs(xmax),abs(ymin),abs(ymax))
    scale=min(scale,44/max_extent)
    transform=lambda p:(50+p[0]*scale,50+p[1]*scale)
    path='M '+fmt(transform(curves[0][0]))
    for start,segments in curves:
        path+=' L '+fmt(transform(start))
        for c1,c2,end in segments:path+=' C '+fmt(transform(c1))+' '+fmt(transform(c2))+' '+fmt(transform(end))
    return path+' Z'

shapes={}
def make(name,geometry): shapes[name]='<path d="'+rounded(*geometry)+'"/>'
def path(name,data): shapes[name]='<path d="'+data+'"/>'
# Reference order and names; lowercase kebab-case filenames.
path('circle','M 50 8 C 73.19596 8 92 26.80404 92 50 C 92 73.19596 73.19596 92 50 92 C 26.80404 92 8 73.19596 8 50 C 8 26.80404 26.80404 8 50 8 Z')
make('square',([(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)],[.3]*4))
make('slanted',template([(.926,.970,.189),(-.021,.967,.187)],2))
path('arch','M 10 52 C 10 28.80404 27.90861 10 50 10 C 72.09139 10 90 28.80404 90 52 L 90 80 C 90 87 86 90 80 90 L 20 90 C 14 90 10 87 10 80 Z')
path('semicircle','M 8 67 C 8 36.07205 26.80404 25 50 25 C 73.19596 25 92 43.80404 92 67 C 92 74 89 78 82 78 L 18 78 C 11 78 8 74 8 67 Z')
shapes['oval']='<ellipse cx="50" cy="50" rx="49" ry="31.36" transform="rotate(-45 50 50)"/>'
make('pill',template([(.961,.039,.426),(1.001,.428,0),(1,.609,1)],2,True))
make('triangle',regular(3))
make('arrow',template([(.5,.892,.313),(-.216,1.05,.207),(.5,-.16,.215),(1.216,1.05,.207)],1))
path('fan','M 22 8 A 70 70 0 0 1 92 78 L 92 80 A 12 12 0 0 1 80 92 L 20 92 A 12 12 0 0 1 8 80 L 8 20 A 12 12 0 0 1 20 8 Z')
make('diamond',template([(.5,1.096,.155),(.04,.5,.155)],2))
make('clamshell',template([(.17,.841,.159),(-.02,.5,.14),(.17,.159,.159)],2))
make('pentagon',regular(5,radius=.509,rounding=.172))
make('gem',([(0,-.53),(.44,-.22),(.49,.30),(0,.53),(-.49,.30),(-.44,-.22)],[.2]*6))
make('very-sunny',template([(.5,1.080,.085),(.358,.843,.085)],8))
make('sunny',star(8,.8,.15,0))
make('4-sided-cookie',template([(1.237,1.237,.258),(.5,.918,.233)],4))
make('6-sided-cookie',template([(.723,.884,.394),(.5,1.099,.398)],6))
make('7-sided-cookie',star(7,.75,.5))
make('9-sided-cookie',star(9,.8,.5))
make('12-sided-cookie',star(12,.8,.5))
make('4-leaf-clover',template([(.5,.074,0),(.725,-.099,.476)],4,True))
make('8-leaf-clover',template([(.5,.036,0),(.758,-.101,.209)],8))
make('burst',star(12,.69,0))
make('soft-burst',star(10,.73,.08))
make('boom',template([(.457,.296,.007),(.5,-.051,.007)],15))
make('soft-boom',template([(.733,.454,0),(.839,.437,.532),(.949,.449,.439),(.998,.478,.174)],16,True))
make('flower',template([(.370,.187,0),(.416,.049,.381),(.479,0,.095)],8,True))
puffy=template([(.5,.053,0),(.545,-.040,.405),(.670,-.035,.426),(.717,.066,.574),(.722,.128,0),(.777,.002,.360),(.914,.149,.660),(.926,.289,.660),(.881,.346,0),(.940,.344,.126),(1.003,.437,.255)],2,True)
make('puffy', ([(x,y*.742) for x,y in puffy[0]],puffy[1]))
make('puffy-diamond',template([(.870,.130,.146),(.818,.357,0),(1,.332,.853)],4,True))
make('ghost-ish',template([(.5,0,1),(1,0,1),(1,1.140,.254),(.575,.906,.253)],1,True))
make('pixel-circle',template([(.5,0,0),(.704,0,0),(.704,.065,0),(.843,.065,0),(.843,.148,0),(.926,.148,0),(.926,.296,0),(1,.296,0)],2,True))
make('pixel-triangle',template([(.110,.5,0),(.113,0,0),(.287,0,0),(.287,.087,0),(.421,.087,0),(.421,.170,0),(.560,.170,0),(.560,.265,0),(.674,.265,0),(.675,.344,0),(.789,.344,0),(.789,.439,0),(.888,.439,0)],1,True))
make('bun',template([(.796,.5,0),(.853,.518,1),(.992,.631,1),(.968,1,1)],2,True))
path('heart','M 50 33 C 36 17 29 4 16 14 C 2 24 4 38 14 51 L 50 92 L 86 51 C 96 38 98 24 84 14 C 71 4 64 17 50 33 Z')

ALIASES = {'rounded-burst':'12-sided-cookie','clover':'4-leaf-clover',
           'starburst':'burst','soft-starburst':'soft-burst'}
# Legacy files remain aliases, but the preview and picker list only canonical names.
for old,new in ALIASES.items():
    (OUT/(old+'.svg')).write_text('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><title>'+new.replace('-',' ')+'</title><g fill="#1D1B20">'+shapes[new]+'</g></svg>\n')
preview=['<svg xmlns="http://www.w3.org/2000/svg" width="800" height="1120" viewBox="0 0 800 1120">','<rect width="800" height="1120" fill="#E5DFF7"/>']
for i,(name,body) in enumerate(shapes.items()):
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="100" height="100">\n  <title>{name.replace("-"," ").title()}</title>\n  <g fill="#1D1B20">{body}</g>\n</svg>\n'
    ET.fromstring(svg);(OUT/(name+'.svg')).write_text(svg)
    row,col=divmod(i,5);x=col*160;y=row*160
    preview += [f'<g fill="#1D1B20" transform="translate({x+30} {y+12})">{body}</g>',f'<text x="{x+80}" y="{y+137}" text-anchor="middle" font-family="sans-serif" font-size="12" fill="#45424B">{name.replace("-"," ")}</text>']
preview.append('</svg>');(OUT/'preview.svg').write_text('\n'.join(preview));print(f'Rebuilt and validated {len(shapes)} canonical SVGs and {len(ALIASES)} compatibility aliases.')

# Equal-distance boundary samples for password character morphs. These are
# derived from the same SVG curves, so editing a shape updates its animation.
import re
import json

def outline(body):
    if body.startswith('<ellipse'):
        points=[]
        for i in range(2048):
            a=i*TAU/2048;x=49*math.cos(a);y=31.36*math.sin(a)
            points.append((50+(x+y)/math.sqrt(2),50+(-x+y)/math.sqrt(2)))
        return points
    path=re.search(r'd="([^"]+)"',body).group(1)
    tokens=re.findall(r'[MLCAZ]|-?\d+(?:\.\d+)?',path)
    result=[];i=0;p=(0,0)
    while i<len(tokens):
        command=tokens[i];i+=1
        if command in ('M','L'):
            p=(float(tokens[i]),float(tokens[i+1]));i+=2;result.append(p)
        elif command=='C':
            values=list(map(float,tokens[i:i+6]));i+=6;a=p;b=tuple(values[:2]);c=tuple(values[2:4]);d=tuple(values[4:])
            for j in range(1,65):
                t=j/64;u=1-t
                result.append(tuple(u*u*u*a[k]+3*u*u*t*b[k]+3*u*t*t*c[k]+t*t*t*d[k] for k in (0,1)))
            p=d
        elif command=='A':
            rx,ry,rotation,large,sweep,x,y=map(float,tokens[i:i+7]);i+=7
            # The fan uses only circular, axis-aligned arcs under 180 degrees.
            q=(x,y);mid=mul(add(p,q),.5);delta=sub(q,p);length=norm(delta)
            normal=unit((-delta[1],delta[0]));h=math.sqrt(max(0,rx*rx-length*length/4))
            center=add(mid,mul(normal,h if sweep else -h))
            a=math.atan2(p[1]-center[1],p[0]-center[0]);b=math.atan2(y-center[1],x-center[0]);span=(b-a)%TAU if sweep else -((a-b)%TAU)
            for j in range(1,65):result.append(add(center,polar(rx,a+span*j/64)))
            p=q
    return result

def resample(points,count=256):
    # Drop zero-length segments and enforce clockwise winding.
    points=[p for i,p in enumerate(points) if i==0 or norm(sub(p,points[i-1]))>1e-8]
    area=sum(points[i][0]*points[(i+1)%len(points)][1]-points[(i+1)%len(points)][0]*points[i][1] for i in range(len(points)))
    if area<0:points.reverse()
    k=min(range(len(points)),key=lambda i:(points[i][1],abs(points[i][0]-50)))
    points=points[k:]+points[:k];points.append(points[0])
    lengths=[norm(sub(points[i+1],points[i])) for i in range(len(points)-1)];total=sum(lengths)
    samples=[];segment=0;distance=0
    for j in range(count):
        target=j*total/count
        while segment<len(lengths)-1 and distance+lengths[segment]<target:
            distance+=lengths[segment];segment+=1
        ratio=(target-distance)/lengths[segment]
        p=add(points[segment],mul(sub(points[segment+1],points[segment]),ratio))
        samples.append([round((p[0]-50)/42,6),round((p[1]-50)/42,6)])
    return samples
geometry={name:resample(outline(body)) for name,body in shapes.items()}
for old,new in ALIASES.items(): geometry[old]=geometry[new]
(OUT/'ShapeGeometry.qml').write_text('pragma Singleton\nimport QtQuick\n\nQtObject {\n    readonly property var names: '+json.dumps(list(shapes),separators=(',',':'))+'\n    readonly property var aliases: '+json.dumps(ALIASES,separators=(',',':'))+'\n    readonly property var outlines: '+json.dumps(geometry,separators=(',',':'))+'\n}\n')
(OUT/'qmldir').write_text('singleton ShapeGeometry 1.0 ShapeGeometry.qml\n')
