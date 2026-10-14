from pathlib import Path
from zipfile import ZipFile
from lxml import etree
import json

SRC = Path('/Users/sophia/Library/CloudStorage/Dropbox/Research/Publications and Presentations/Sleep/Papers/IotaDemographics/Version3/IotaDemographics_V3.2.docx')
OUT = Path('/Users/sophia/Documents/Code/iota-demographics/manuscript-review/work')
NS = {'w':'http://schemas.openxmlformats.org/wordprocessingml/2006/main', 'a':'http://schemas.openxmlformats.org/drawingml/2006/main', 'r':'http://schemas.openxmlformats.org/officeDocument/2006/relationships', 'm':'http://schemas.openxmlformats.org/officeDocument/2006/math'}
with ZipFile(SRC) as z:
    root = etree.fromstring(z.read('word/document.xml'))
    relroot = etree.fromstring(z.read('word/_rels/document.xml.rels'))
    rels = {r.get('Id'):r.get('Target') for r in relroot}
    paragraphs = []
    image_map = []
    fields = []
    for idx, p in enumerate(root.xpath('//w:body//w:p', namespaces=NS), 1):
        parts = []
        symbols = {'F0B1':'±','F0A3':'≤','F0B3':'≥'}
        for node in p.xpath('.//w:t[not(ancestor::w:del)] | .//m:t | .//w:sym[not(ancestor::w:del)] | .//w:tab | .//w:br', namespaces=NS):
            if node.tag.endswith('}sym'):
                parts.append(symbols.get(node.get('{'+NS['w']+'}char'), '[SYMBOL]'))
            elif node.tag.endswith('}tab'):
                parts.append('\t')
            elif node.tag.endswith('}br'):
                parts.append('\n')
            else:
                parts.append(node.text or '')
        text = ''.join(parts)
        style = p.xpath('./w:pPr/w:pStyle/@w:val', namespaces=NS)
        imgs = p.xpath('.//a:blip/@r:embed', namespaces=NS)
        instructions = p.xpath('.//w:instrText/text()', namespaces=NS)
        item = {'id':f'P{idx:04d}', 'style':style[0] if style else '', 'text':text, 'images':[rels.get(i,i) for i in imgs]}
        paragraphs.append(item)
        if imgs: image_map.append(item)
        if instructions: fields.append({'paragraph':item['id'], 'display':text,'instructions':instructions})
    (OUT/'paragraphs.json').write_text(json.dumps(paragraphs, ensure_ascii=False, indent=2))
    (OUT/'manuscript.txt').write_text('\n\n'.join(f"[{p['id']}] ({p['style']}) {p['text']}" + (f"\nIMAGES: {', '.join(p['images'])}" if p['images'] else '') for p in paragraphs))
    (OUT/'fields.json').write_text(json.dumps(fields, ensure_ascii=False, indent=2))
    (OUT/'image_map.json').write_text(json.dumps(image_map, ensure_ascii=False, indent=2))
    media = OUT/'media'
    media.mkdir(exist_ok=True)
    for name in z.namelist():
        if name.startswith('word/media/'):
            (media/Path(name).name).write_bytes(z.read(name))
    tables = root.xpath('//w:tbl', namespaces=NS)
    (OUT/'tables.txt').write_text('\n\n'.join('TABLE '+str(i)+'\n'+'\n'.join(' | '.join(''.join(c.xpath('.//w:t/text()',namespaces=NS)) for c in row.xpath('./w:tc',namespaces=NS)) for row in t.xpath('./w:tr',namespaces=NS)) for i,t in enumerate(tables,1)))
    print(json.dumps({'paragraphs':len(paragraphs),'words':sum(len(p['text'].split()) for p in paragraphs),'images':image_map,'tables':len(tables),'tracked_insertions':len(root.xpath('//w:ins',namespaces=NS)),'tracked_deletions':len(root.xpath('//w:del',namespaces=NS))},ensure_ascii=False,indent=2))
