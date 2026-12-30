"""Piezas para añadir una función al mod sin olvidar ningún archivo. Se usa desde un guion, en la raíz del repositorio:

    import sys; sys.path.insert(0, "tools"); from piezas import *

  sub(fichero, (antes, después)…)  sustituye texto que aparece una sola vez (rutas relativas a media/lua; con / delante, a la raíz)
  escribe, corta, textos, quita, iconos, ajuste, contrato, migra, servicio, requiere, empieza, cadencia, doc, leeme
"""
import json,re,pathlib,subprocess,sys
M=pathlib.Path('workshop/Contents/mods/LosNuestros/42.23/media/lua')
def sub(f,*pares):
    p=M/f if not f.startswith('/') else pathlib.Path(f[1:]); s=p.read_text()
    for a,b in pares:
        assert s.count(a)==1,(f,s.count(a),a[:90]); s=s.replace(a,b)
    p.write_text(s)
def corta(f,ini,fin,nuevo):
    p=M/f; s=p.read_text(); i=s.index(ini); j=s.index(fin,i); p.write_text(s[:i]+nuevo+s[j:])
R=pathlib.Path('.'); I='IGUI_LosNuestros_'; X='Sandbox_LosNuestros_'
def textos(d,f='IG_UI',pre=I,cambia=False):
    p=M/f'shared/Translate/ES/{f}.json'; j=json.loads(p.read_text())
    for k,v in d.items():
        assert cambia==((pre+k) in j),k
        j[pre+k]=v
    p.write_text(json.dumps(j,ensure_ascii=False,indent=4)+'\n')
def quita(*ks,f='IG_UI',pre=I):
    p=M/f'shared/Translate/ES/{f}.json'; j=json.loads(p.read_text())
    for k in ks: del j[pre+k]
    p.write_text(json.dumps(j,ensure_ascii=False,indent=4)+'\n')
def iconos(**d):
    p=R/'art/iconos.json'; s=p.read_text().rstrip(); assert s.endswith('}')
    j=json.loads(s); assert not set(d)&set(j),set(d)&set(j)
    s=s[:-1].rstrip()+',\n\n    '+', '.join(f'"{k}": "{v}"' for k,v in d.items())+'\n}\n'
    json.loads(s); p.write_text(s)
    r=subprocess.run([sys.executable,'tools/art.py'],capture_output=True,text=True); assert r.returncode==0,r.stdout+r.stderr
def ajuste(id,tipo,defecto,icono,grupo,nombre,ayuda,opciones=None,tras=None,**n):
    d=str(defecto).lower() if isinstance(defecto,bool) else str(defecto)
    extra=''.join(f'{k} = {v}, ' for k,v in n.items())
    if opciones: extra+=f'opciones = {len(opciones)}, '
    linea=f'    {{ id = "{id}", tipo = "{tipo}", {extra}defecto = {d}, icono = "{icono}", grupo = "{grupo}" }},\n'
    p=M/'shared/LosNuestros/LN_Config.lua'; s=p.read_text()
    i=[m.end() for m in re.finditer(r'(?m)^    \{ id = "\w+".*grupo = "'+grupo+r'" \},\n',s)]
    k=i[-1] if i else s.index('    { id = "Medidor"')
    p.write_text(s[:k]+linea+s[k:])
    q=pathlib.Path(str(M).replace('/lua',''))/'sandbox-options.txt'
    lim=''.join(f'{k} = {v}, ' for k,v in n.items() if k!='paso')+(f'numValues = {len(opciones)}, ' if opciones else '')
    q.write_text(q.read_text().rstrip('\n')+f'\n\noption LosNuestros.{id}\n{{\n    type = {tipo}, {lim}default = {d},\n    page = LosNuestros, translation = LosNuestros_{id},\n}}\n')
    t={id:nombre,id+'_tooltip':ayuda}
    for a,o in enumerate(opciones or [],1): t[f'{id}_option{a}']=o
    textos(t,'Sandbox',X)
def contrato(parte,*fs):
    l='", "'.join(fs)
    sub('shared/LosNuestros/LN_Contrato.lua',('    ruedas = {',f'    {parte} = {{ "{l}" }},\n    ruedas = {{'))
def migra(cuerpo,nota):
    p=M/'shared/LosNuestros/LN_Estado.lua'; s=p.read_text(); n=int(re.search(r'ESQUEMA = (\d+)',s)[1])+1
    s=s.replace(f'ESQUEMA = {n-1}',f'ESQUEMA = {n}').replace('}\n\nfunction Estado.datos()',f'    [{n}] = function(d) {cuerpo} end, -- {nota}\n}}\n\nfunction Estado.datos()'); p.write_text(s)
A='server/LosNuestros/LN_Arranque.lua'
def servicio(txt): sub(A,('local enMarcha = false\n',txt+'\nlocal enMarcha = false\n'))
def requiere(*ms): sub(A,('require "LosNuestros/LN_Radio"\n','require "LosNuestros/LN_Radio"\n'+''.join(f'require "LosNuestros/{m}"\n' for m in ms)))
def empieza(txt): sub(A,('    if enMarcha then return end\n',txt+'\n    if enMarcha then return end\n'))
def cadencia(txt): sub(A,('    Events.OnTick.Add(function() LN.cada("Senal"',txt+'\n    Events.OnTick.Add(function() LN.cada("Senal"'))
def escribe(f,s): (M/f).write_text(s.lstrip('\n'))
def doc(servidor='',puentes='',cliente='',regla='',tras='- **Trabajo.** Solo se trabaja'):
    p=pathlib.Path('CLAUDE.md'); s=p.read_text()
    if servidor: s,n=re.subn(r'(LN_Existencias \([^)]*\)[^\n]*)',lambda m:m[1]+'   '+servidor,s,count=1); assert n==1,'falta LN_Existencias en CLAUDE.md'
    if puentes: s=re.sub(r'(LN_PuenteFabricar[^\n]*),\n',lambda m:m[1]+', '+puentes+',\n',s,count=1)
    if cliente: s=re.sub(r'(LN_FilasGuia \(página Ayuda[^\n]*)',lambda m:cliente+'\n                       '+m[1],s,count=1)
    if regla: assert s.count(tras)==1; s=s.replace(tras,regla.strip('\n')+'\n'+tras)
    p.write_text(s)
def leeme(ancla,txt):
    p=pathlib.Path('README.md'); s=p.read_text(); assert s.count(ancla)==1; p.write_text(s.replace(ancla,txt.lstrip('\n')+ancla))
