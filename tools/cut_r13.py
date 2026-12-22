import sys; sys.path.insert(0,'/home/claude/huemend/tools')
import numpy as np
from PIL import Image
from scipy import ndimage
from cut_art import key, alpha_out, pieces, fit
raw='/mnt/project-files/merge2/art/raw/'; S='Huemend/Resources/Sprites/'; C='Huemend/Resources/Scenes/'
for l in ["square","meadow","orchard","yard","cave","teagarden","harbor","lighthouse"]:
    Image.open(raw+f'loc_{l}_gold.png').convert('RGB').save(C+f'loc_{l}_gold.jpg',quality=84)
def one(name,out,size):
    im=Image.open(raw+name+'.png'); a,bg,mag=key(im); fg=~bg
    fg=ndimage.binary_fill_holes(fg) if name in ('ic_gild','ic_odds','album_banner','wheel_grand','badge_quick') else fg
    rgba=Image.fromarray(alpha_out(a,fg,mag)); rgba=rgba.crop(rgba.split()[-1].getbbox())
    fit(rgba,size).save(S+out+'.webp',quality=92,method=4); print(out,fit(rgba,size).size)
one('ic_gild','ic_gild',160); one('badge_quick','badge_quick',256); one('ic_padlock','ic_lock',128)
one('ic_odds','ic_odds',128); one('album_banner','album_banner',1024); one('wheel_grand','wheel_grand',512)
ref=Image.open(S+'outfit_toby_0.webp').size
for v in ('mira','gus'):
    ps=pieces(raw+f'outfit_{v}.png'); print(v,len(ps))
    for k,p in enumerate(ps[:2]):
        im=p if isinstance(p,Image.Image) else p[0]
        fit(im,512).save(S+f'outfit_{v}_{k}.webp',quality=92,method=4)
