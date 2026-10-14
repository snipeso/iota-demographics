from pathlib import Path
from PIL import Image
root = Path('/Users/sophia/Documents/Code/iota-demographics/manuscript-review/work')
out = root/'previews'
out.mkdir(exist_ok=True)
for p in sorted((root/'media').iterdir()):
    if p.suffix.lower() not in ['.png','.tif','.tiff']: continue
    im = Image.open(p).convert('RGB')
    im.thumbnail((1600,2200))
    im.save(out/(p.stem+'.png'))
    print(p.name, Image.open(p).size, '=>', im.size)
