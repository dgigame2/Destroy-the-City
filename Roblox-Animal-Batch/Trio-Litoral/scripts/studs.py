"""Original rounded square relief. One tile per pitch in object space."""
import bpy
from math import hypot
from mathutils import Vector

def height(x,y):
    # SDF for a round-cornered square. Ease the bevel into the flat top.
    a,b=abs(x-.5)-.22,abs(y-.5)-.22
    edge=hypot(max(0,a),max(0,b))+min(max(a,b),0)-.069
    t=max(0,min(1,.5-edge/.105))
    return t*t*(3-2*t)

def tile(folder,n=128):
    result=None
    for label in ('StudHeight','StudNormal'):
        image=bpy.data.images.new(label,width=n,height=n,alpha=False)
        image.colorspace_settings.name='Non-Color'
        buf=[]
        eps=1/n
        for j in range(n):
            y=(j+.5)/n
            for i in range(n):
                x=(i+.5)/n
                if label=='StudHeight':
                    buf.extend([height(x,y)]*3+[1.])
                else:
                    dx=height(x+eps,y)-height(x-eps,y)
                    dy=height(x,y+eps)-height(x,y-eps)
                    v=Vector((-dx,-dy,2*eps/.046)).normalized()
                    buf.extend([.5+.5*c for c in v]+[1.])
        image.pixels.foreach_set(buf)
        image.update()
        image.filepath_raw=str(folder/(label+'.png'))
        image.file_format='PNG'
        image.save()
        if label=='StudHeight':
            image.pack()
            image.filepath_raw='//StudHeight.png'
            result=image
        else:
            bpy.data.images.remove(image)
    return result

def finish(objects,folder,pitch=.22,strength=.68):
    if pitch<=0 or not 0<=strength<=1:
        raise ValueError('Choose a positive spacing and strength between 0 and 1')
    image=tile(folder)
    cache={}
    for ob in objects:
        if ob.type!='MESH' or not ob.active_material: raise ValueError(ob.name)
        source=ob.active_material
        if source not in cache:
            mat=source.copy()
            mat.name=source.name+'_Studs'
            cache[source]=mat
            nodes=mat.node_tree.nodes
            links=mat.node_tree.links
            shader=next(node for node in nodes if node.type=='BSDF_PRINCIPLED')
            def node(kind,x):
                o=nodes.new('ShaderNode'+kind)
                o.location=(x,-220)
                return o
            coords=node('TexCoord',-1220)
            scale=node('VectorMath',-1010)
            scale.label='Repeats per unit'
            scale.operation='SCALE'
            scale.inputs['Scale'].default_value=1/pitch
            tex=node('TexImage',-805)
            tex.image=image
            tex.projection='BOX'
            tex.projection_blend=.19
            tex.extension='REPEAT'
            bump=node('Bump',-460)
            bump.inputs['Strength'].default_value=strength
            bump.inputs['Distance'].default_value=pitch*.046
            links.new(coords.outputs['Object'],scale.inputs[0])
            links.new(scale.outputs[0],tex.inputs['Vector'])
            links.new(tex.outputs['Color'],bump.inputs['Height'])
            links.new(bump.outputs['Normal'],shader.inputs['Normal'])
        ob.active_material=cache[source]
