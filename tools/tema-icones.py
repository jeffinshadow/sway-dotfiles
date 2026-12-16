# Gera os ícones do painel (SVG) a partir da Symbols Nerd Font, centrados numa caixa 24x24: uma cor por estado.
import sys
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
f=TTFont('/usr/share/fonts/TTF/SymbolsNerdFont-Regular.ttf'); gs=f.getGlyphSet(); cm=f.getBestCmap()
dest,off,on=sys.argv[1:4]; so=sys.argv[4:]   # nomes opcionais: gera só esses
I=dict(jogo=0xf0297,tv=0xf0502,cafeina=0xf0176,luz=0xf0594,perturbe=0xf009b,freesync=0xf04c5,fone=0xf00b0,chat=0xf0b79,agente=0xf06a9,wifi=0xf05a9,bluetooth=0xf00af,espelhar=0xf037a)
for n,c in I.items():
    if so and n not in so: continue
    g=gs[cm[c]]; b=BoundsPen(gs); g.draw(b); x0,y0,x1,y1=b.bounds
    e=21/max(x1-x0,y1-y0); p=SVGPathPen(gs,ntos=lambda v:'%.2f'%v); g.draw(TransformPen(p,(e,0,0,-e,12-e*(x0+x1)/2,12+e*(y0+y1)/2)))
    for s,cor in (('off',off),('on',on)): open(f'{dest}/{n}-{s}.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path fill="{cor}" d="{p.getCommands()}"/></svg>')
corte='<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="%s" stroke-width="2" stroke-linecap="round"><path d="M4 8V6a2 2 0 0 1 2-2h2M16 4h2a2 2 0 0 1 2 2v2M20 16v2a2 2 0 0 1-2 2h-2M8 20H6a2 2 0 0 1-2-2v-2"/></svg>'
for s,cor in (('off',off),('on',on)): open(f'{dest}/corte-{s}.svg','w').write(corte%cor)
