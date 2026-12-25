#!/usr/bin/env python3
"""Monta as capturas da loja (1080x1920) em store/screenshots/<idioma>/.

Rodar em app/:  python3 store/src/capturas.py
Precisa do Flutter e do Google Chrome.
"""
import json
import pathlib
import subprocess
import tempfile

APP = pathlib.Path(__file__).resolve().parents[2]
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
ORDER = ['painel', 'arrastar', 'formatos', 'metricas', 'temas', 'neon', 'diagnostico', 'inclinacao']
TEXT = {
    'pt': [
        ('Monte o painel do seu carro', 'Você escolhe o que aparece na tela'),
        ('Arraste e mude o tamanho', 'Cada bloco vai para onde você quiser'),
        ('Escolha o formato', 'Número, barra, arco, ponteiro ou gráfico'),
        ('Mais de 50 métricas', 'As disponíveis dependem do carro'),
        ('6 temas de painel', 'Do clássico ao esportivo'),
        ('O mesmo painel, outro estilo', 'Troque de tema quando quiser'),
        ('Leia os códigos de falha', 'Veja a luz de injeção e apague os códigos'),
        ('Inclinômetro para trilhas', 'Funciona até sem adaptador OBD2'),
    ],
    'en': [
        ('Build your car’s dashboard', 'You choose what is on screen'),
        ('Drag and resize', 'Put every block where you want it'),
        ('Pick a format', 'Number, bar, arc, needle or graph'),
        ('More than 50 metrics', 'Available data varies by car'),
        ('6 dashboard themes', 'From classic to sporty'),
        ('Same dashboard, new style', 'Switch themes anytime'),
        ('Read fault codes', 'See the check engine light and clear codes'),
        ('Inclinometer for trails', 'Works even without an OBD2 adapter'),
    ],
    'es': [
        ('Arma el panel de tu auto', 'Tú eliges qué aparece en la pantalla'),
        ('Arrastra y cambia el tamaño', 'Cada bloque va donde quieras'),
        ('Elige el formato', 'Número, barra, arco, aguja o gráfico'),
        ('Más de 50 métricas', 'Las disponibles dependen del auto'),
        ('6 temas de panel', 'Del clásico al deportivo'),
        ('El mismo panel, otro estilo', 'Cambia de tema cuando quieras'),
        ('Lee los códigos de falla', 'Mira la luz de check engine y borra códigos'),
        ('Inclinómetro para senderos', 'Funciona incluso sin adaptador OBD2'),
    ],
}
GLOW = {'neon': '#7a3cff', 'diagnostico': '#ff3030', 'inclinacao': '#00ff42'}
PAGE = '''<!doctype html><meta charset="utf-8"><style>
@font-face{{font-family:R;font-weight:400;src:url("{fonts}/Roboto-Regular.ttf")}}
@font-face{{font-family:R;font-weight:800;src:url("{fonts}/Roboto-Black.ttf")}}
*{{box-sizing:border-box;margin:0}}
body{{width:1080px;height:1920px;overflow:hidden;background:#050706;color:#f7f3f7;font-family:R;text-align:center;position:relative}}
.glow{{position:absolute;inset:0;background:radial-gradient(760px 620px at 50% 24%,{glow}55,transparent 72%)}}
.t{{position:absolute;top:0;left:50px;right:50px;height:334px;display:flex;flex-direction:column;justify-content:center}}
h1{{font-size:70px;font-weight:800;line-height:1.05;letter-spacing:-1px;white-space:nowrap}}
p{{font-size:40px;line-height:1.25;margin-top:20px;color:#c9cfca}}
.f{{position:absolute;left:164px;top:334px;width:752px;height:1532px;border-radius:66px;background:#000;border:10px solid #2b302c;overflow:hidden}}
.f img{{width:732px;display:block}}
.h{{position:absolute;top:18px;left:353px;width:26px;height:26px;border-radius:50%;background:#000;border:2px solid #222}}
.c{{position:absolute;top:18px;left:46px;font-size:25px}}
.b{{position:absolute;top:19px;right:46px;width:42px;height:22px;border:2.5px solid #f7f3f7;border-radius:6px;padding:2px}}
.b:before{{content:"";display:block;width:80%;height:100%;background:#f7f3f7;border-radius:2px}}
</style><div class="glow"></div><div class="t"><h1>{title}</h1><p>{sub}</p></div>
<div class="f"><img src="{img}"><div class="c">10:00</div><div class="h"></div><div class="b"></div></div>'''


def main():
    root = json.loads(subprocess.check_output(['flutter', '--version', '--machine']))['flutterRoot']
    fonts = f'file://{root}/bin/cache/artifacts/material_fonts'
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(['flutter', 'test', '--no-pub', 'store/src/telas_test.dart', f'--dart-define=OUT={tmp}'],
                       cwd=APP, check=True)
        for lang, texts in TEXT.items():
            out = APP / 'store/screenshots' / lang
            out.mkdir(parents=True, exist_ok=True)
            for i, (name, (title, sub)) in enumerate(zip(ORDER, texts), 1):
                html = pathlib.Path(tmp) / 'p.html'
                html.write_text(PAGE.format(fonts=fonts, glow=GLOW.get(name, '#00c8c8'), title=title, sub=sub,
                                            img=f'{lang}-{name}.png'))
                subprocess.run([CHROME, '--headless=new', '--hide-scrollbars', '--allow-file-access-from-files',
                                '--force-device-scale-factor=1', '--window-size=1080,1920', f'--user-data-dir={tmp}/chrome',
                                f'--screenshot={out}/{i:02d}-{name}.png', html.as_uri()],
                               check=True, stderr=subprocess.DEVNULL)


main()
