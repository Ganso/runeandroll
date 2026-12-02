#!/usr/bin/env python3
"""Builds the concept deck of Rune & Roll (docs/GDD.md as slides) and prints it to PDF with Chromium.

    python3 tools/presentacion/construir.py

Writes docs/presentacion/index.html (1920×1080 pages, images from docs/presentacion/img/) and
docs/presentacion/RuneAndRoll_concepto.pdf.
"""
import os
import random
import subprocess

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "docs", "presentacion")

INK = "#2b2236"
GEMS = {
    "espada": ("#d8473a", '<path d="M50 5 L59 19 L59 60 L41 60 L41 19 Z"/><rect x="26" y="59" width="48" height="9" rx="4"/>'
                          '<rect x="44" y="68" width="12" height="17" rx="3"/><circle cx="50" cy="90" r="6"/>'),
    "escudo": ("#3b7dd8", '<path d="M50 7 L87 19 L83 55 Q77 80 50 94 Q23 80 17 55 L13 19 Z"/>'
                          '<path d="M50 22 L72 29 L69 54 Q65 70 50 79 Z" fill="#8fb8ef" stroke="none"/>'),
    "pocion": ("#3fae5a", '<rect x="40" y="9" width="20" height="10" rx="3" fill="#9a6a3c"/><rect x="42" y="18" width="16" height="22"/>'
                          '<circle cx="50" cy="63" r="29"/><ellipse cx="40" cy="55" rx="7" ry="10" fill="#a8e6b4" stroke="none"/>'),
    "mana": ("#8a5cd6", '<polygon points="50,5 81,28 73,80 50,95 27,80 19,28"/><polygon points="50,5 62,30 50,95 38,30" fill="#b99cf0" stroke="none"/>'),
    "oro": ("#e8b021", '<circle cx="50" cy="50" r="40"/><circle cx="50" cy="50" r="27" fill="none" stroke="#a8740c" stroke-width="5"/>'),
    "estrella": ("#fff3cf", '<polygon points="50,3 62,38 97,50 62,62 50,97 38,62 3,50 38,38"/>'),
}


def gem(kind, size=64):
    colour, body = GEMS[kind]
    return (f'<svg class="gem" width="{size}" height="{size}" viewBox="0 0 100 100"><g fill="{colour}" stroke="{INK}" '
            f'stroke-width="5" stroke-linejoin="round">{body}</g></svg>')


def d20(n, size=90, fill="#f4d35e"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 100 100"><polygon points="50,3 93,27 93,73 50,97 7,73 7,27" '
            f'fill="{fill}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/><polygon points="50,22 76,66 24,66" fill="none" '
            f'stroke="{INK}" stroke-width="3" opacity=".45"/><text x="50" y="58" text-anchor="middle" font-family="Noto Serif" '
            f'font-weight="800" font-size="26" fill="{INK}">{n}</text></svg>')


def board(n=8, cell=40, seed=11):
    rnd = random.Random(seed)
    kinds = list(GEMS)
    cells = "".join(f'<div class="cell">{gem(rnd.choice(kinds), cell - 6)}</div>' for _ in range(n * n))
    return f'<div class="board" style="grid-template-columns:repeat({n},{cell}px)">{cells}</div>'


CSS = """
@page { size: 1920px 1080px; margin: 0; }
* { box-sizing: border-box; }
html, body { margin: 0; padding: 0; }
body { font-family: 'Noto Sans', 'DejaVu Sans', sans-serif; color: #2b2236; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
.slide { width: 1920px; height: 1080px; position: relative; overflow: hidden; page-break-after: always; break-after: page;
         display: flex; flex-direction: column; justify-content: center;
         background: radial-gradient(ellipse at 20% 0%, #fffaf0 0%, #f6efe0 55%, #eadfc8 100%); padding: 90px 110px; }
.slide.dark { background: radial-gradient(ellipse at 70% 30%, #3b3150 0%, #241c31 70%); color: #f6efe0; }
h1, h2, h3 { font-family: 'Noto Serif', 'DejaVu Serif', serif; margin: 0; letter-spacing: -0.01em; }
h1 { font-size: 150px; font-weight: 900; line-height: .95; }
h2 { font-size: 76px; font-weight: 800; line-height: 1.04; margin-bottom: 26px; }
h3 { font-size: 36px; font-weight: 800; margin-bottom: 10px; }
p, li { font-size: 31px; line-height: 1.42; }
.kicker { font-size: 24px; font-weight: 700; letter-spacing: .22em; text-transform: uppercase; color: #3d8b4f; margin-bottom: 18px; }
.dark .kicker { color: #8fd19e; }
.lead { font-size: 40px; line-height: 1.32; max-width: 1150px; }
.muted { color: #6d6278; }
.dark .muted { color: #b9aecb; }
.row { display: flex; gap: 48px; }
.col { flex: 1; }
.card { background: #fffdf7; border: 3px solid #2b2236; border-radius: 26px; padding: 30px 34px; box-shadow: 8px 8px 0 rgba(43,34,54,.14); }
.dark .card { background: #352b47; border-color: #f6efe0; box-shadow: 8px 8px 0 rgba(0,0,0,.3); }
.card p, .card li { font-size: 27px; }
.tag { display: inline-block; font-size: 20px; font-weight: 800; letter-spacing: .1em; text-transform: uppercase; padding: 6px 14px;
       border-radius: 999px; background: #2b2236; color: #f6efe0; }
.foot { position: absolute; left: 110px; right: 110px; bottom: 44px; display: flex; justify-content: space-between; font-size: 20px; color: #8a7f95; }
.dark .foot { color: #8f84a3; }
.gem { display: block; }
table { border-collapse: collapse; width: 100%; }
th, td { text-align: left; padding: 14px 18px; font-size: 26px; vertical-align: top; border-bottom: 2px solid rgba(43,34,54,.15); }
th { font-family: 'Noto Serif', serif; font-size: 24px; letter-spacing: .06em; text-transform: uppercase; color: #6d6278; }
.board { display: grid; gap: 0; background: #3a2f4a; padding: 8px; border-radius: 14px; }
.cell { width: 100%; aspect-ratio: 1; display: flex; align-items: center; justify-content: center; background: rgba(255,255,255,.06); }
.cell:nth-child(odd) { background: rgba(255,255,255,.11); }
.log { font-family: 'DejaVu Sans Mono', monospace; font-size: 25px; line-height: 1.55; background: #241c31; color: #f6efe0;
       border-radius: 22px; padding: 34px 40px; border: 3px solid #2b2236; }
.log b { color: #f4d35e; } .log i { color: #8fd19e; font-style: normal; } .log u { color: #ff9b85; text-decoration: none; }
.big-quote { font-family: 'Noto Serif', serif; font-size: 54px; font-weight: 700; line-height: 1.2; }
.num { font-family: 'Noto Serif', serif; font-size: 96px; font-weight: 900; line-height: 1; color: #3d8b4f; }
"""


def foot(n):
    return f'<div class="foot"><span>Rune &amp; Roll · Documento de concepto</span><span>GeeseBumps · {n}</span></div>'


def slides():
    s = []
    # 1 · Cover
    s.append(f'''<section class="slide dark" style="padding:0">
      <div style="position:absolute;left:110px;top:150px;width:1000px">
        <div class="kicker">GeeseBumps presenta</div>
        <h1 style="color:#fff3cf">Rune &amp;<br>Roll</h1>
        <p class="lead" style="margin-top:40px;color:#f6efe0">Un <i>match-3</i> en el que cada línea es una tirada de dados.
        Arriba juegas con gemas; abajo, tu héroe lucha con reglas de rol y los dados ruedan a la vista.</p>
        <p class="muted" style="font-size:24px;margin-top:60px">Documento de concepto · diciembre de 2026 · Android, web y escritorio · Gratis, sin anuncios</p>
      </div>
      <div style="position:absolute;right:150px;bottom:40px;width:480px;height:80px;border-radius:50%;background:rgba(0,0,0,.35)"></div>
      <img src="img/ulf_arena.png" style="position:absolute;right:170px;bottom:60px;height:960px">
      <div style="position:absolute;left:1010px;top:110px">{d20(20, 150)}</div>
    </section>''')
    # 2 · The idea
    s.append(f'''<section class="slide">
      <div class="kicker">La idea</div>
      <h2>Arriba juegas. Abajo luchas.<br>Los dados se ven.</h2>
      <div class="row" style="margin-top:50px">
        <div class="col card"><div style="display:flex;gap:10px;margin-bottom:18px">{gem("espada")}{gem("escudo")}{gem("pocion")}</div>
          <h3>Un tablero de gemas</h3><p>Un <i>match-3</i> de verdad, con potenciadores, cascadas y combinaciones. Es el motor de Dulce Voltaje, el minijuego de Notrunner, ya probado.</p></div>
        <div class="col card"><div style="display:flex;gap:10px;margin-bottom:18px">{gem("mana")}{gem("oro")}{gem("estrella")}</div>
          <h3>Un combate de rol</h3><p>Reglas de quinta edición adaptadas: CA, PG, ventaja, críticos, salvaciones, subclases. Enemigos sueltos, grupos y jefes.</p></div>
        <div class="col card"><div style="margin-bottom:18px">{d20(20, 64)}</div>
          <h3>Tiradas a la vista</h3><p>Cada acción enseña su tirada completa. No hay porcentajes ocultos: todo lo que pasa abajo sale de lo que haces arriba.</p></div>
      </div>
      <p class="big-quote" style="margin-top:60px">Si tardas, te golpean. Si encadenas, aciertas con ventaja.<br>Si haces un potenciador, críticos.</p>
      {foot(2)}
    </section>''')
    # 3 · The screen
    s.append(f'''<section class="slide">
      <div class="row" style="gap:90px">
        <div style="width:470px;flex:none">
          <div style="background:#1d1726;border-radius:54px;padding:22px;box-shadow:14px 14px 0 rgba(43,34,54,.18)">
            <div style="background:#f6efe0;border-radius:36px;overflow:hidden;height:836px;display:flex;flex-direction:column">
              <div style="display:flex;justify-content:space-between;align-items:center;padding:12px 18px;font-size:17px;font-weight:800">
                <span>PG <span style="display:inline-block;width:110px;height:12px;border-radius:6px;background:linear-gradient(90deg,#d8473a 80%,#e7d9c3 80%);vertical-align:middle"></span> 14/18</span>
                <span style="color:#8a5cd6">Maná ◆◆◆◇◇</span><span style="color:#a8740c">Oro 37</span></div>
              <div style="padding:0 18px">{board(8, 49)}</div>
              <div style="display:flex;gap:8px;padding:10px 18px">
                <span class="tag" style="font-size:15px;background:#8a5cd6">Furia · 4</span><span class="tag" style="font-size:15px;background:#5b4e6d">Temerario</span>
                <span class="tag" style="font-size:15px;background:#cfc3ae;color:#2b2236">·</span></div>
              <div style="flex:1;position:relative;background:linear-gradient(#cfe3b8,#9cc58a)">
                <img src="img/ulf_arena.png" style="position:absolute;left:24px;bottom:12px;height:240px">
                <div style="position:absolute;right:24px;top:22px;width:170px;font-size:15px;font-weight:800">
                  <div>Goblin 7/7</div><div style="height:9px;border-radius:5px;background:linear-gradient(90deg,#e8b021 70%,#fff 70%);margin:4px 0 12px"></div>
                  <div>Chamán 9/9 ❄</div><div style="height:9px;border-radius:5px;background:linear-gradient(90deg,#e8b021 35%,#fff 35%);margin-top:4px"></div></div>
                <div style="position:absolute;left:150px;top:118px">{d20(14, 70)}</div>
                <div style="position:absolute;left:118px;top:196px;font-size:15px;font-weight:800;background:#fffdf7;border-radius:10px;padding:4px 10px;border:2px solid #2b2236">14 + 5 = 19 → impacto</div>
              </div>
            </div>
          </div>
        </div>
        <div class="col">
          <div class="kicker">La pantalla</div>
          <h2>Un teléfono en vertical, partido en dos</h2>
          <ul style="padding-left:30px">
            <li><b>Tablero de 8×8</b> arriba: seis gemas temáticas.</li>
            <li><b>Franja de runas</b>: las habilidades se lanzan al tener maná.</li>
            <li><b>Arena</b> abajo: el héroe a la izquierda y hasta cuatro enemigos a la derecha, cada uno con su barra de iniciativa y su <b>intención</b> visible.</li>
            <li><b>Dados en 3D</b> rodando sobre la arena, con la fórmula escrita al lado.</li>
            <li>Opción de accesibilidad: tablero abajo, más cerca del pulgar.</li>
          </ul>
        </div>
      </div>
      {foot(3)}
    </section>''')
    # 4 · Gems
    rows = [("espada", "Espada", "Ataque: d20 + ataque contra la CA del objetivo; si acierta, el daño del arma."),
            ("escudo", "Escudo", "Guardia: el siguiente ataque enemigo va con desventaja (hasta tres cargas)."),
            ("pocion", "Poción", "Cura: tu dado de golpe + CON. A 0 PG, una línea de Pociones te levanta."),
            ("mana", "Maná", "Carga las runas de habilidad: Furia, Proyectil mágico, Presa marcada…"),
            ("oro", "Oro", "A la bolsa del combate: equipo, frascos y la reconstrucción de la posada."),
            ("estrella", "Estrella", "Experiencia extra, para premiar el buen juego sin hacerlo obligatorio.")]
    cards = "".join(f'''<div class="card" style="display:flex;gap:26px;align-items:center;padding:24px 30px">{gem(k, 92)}
        <div><h3 style="font-size:34px;margin-bottom:4px">{name}</h3><p style="margin:0;font-size:25px">{text}</p></div></div>''' for k, name, text in rows)
    s.append(f'''<section class="slide">
      <div class="kicker">El tablero</div>
      <h2>Seis gemas, seis acciones</h2>
      <div style="display:grid;grid-template-columns:1fr 1fr;gap:26px 34px;margin-top:20px">{cards}</div>
      <p style="margin-top:34px"><b>Cascadas = Impulso</b>: Desde la segunda oleada de una jugada, las Espadas atacan con ventaja (2d20, el mayor).
      Cada gema tiene forma y color propios, también para quien no distingue colores.</p>
      {foot(4)}
    </section>''')
    # 5 · Clock
    s.append(f'''<section class="slide dark">
      <div class="kicker">El reloj</div>
      <h2 style="color:#fff3cf">Si tardas, te golpean</h2>
      <div class="row" style="margin-top:30px;align-items:center">
        <div class="col">
          <div class="num" style="color:#f4d35e">6 s</div>
          <p class="lead" style="color:#f6efe0">Un asalto dura seis segundos, como en la mesa de rol. Cada enemigo llena su barra en un asalto y actúa.</p>
        </div>
        <div class="col">
          <ul style="padding-left:30px">
            <li><b>Solo cuenta el tiempo de pensar</b>: Mientras caen las cascadas, el reloj se para.</li>
            <li><b>Nada pilla por sorpresa</b>: Sobre cada barra se ve qué hará el enemigo (atacar, congelar, invocar).</li>
            <li><b>Modo tranquilo</b>: Las barras avanzan por jugadas, no por segundos. Mismas recompensas.</li>
            <li><b>Dificultad</b>: Asaltos de 8, 6 o 5 s. Jugar en fácil no se castiga.</li>
          </ul>
        </div>
      </div>
      <div style="margin-top:40px;height:46px;border-radius:23px;background:#352b47;border:3px solid #f6efe0;position:relative;overflow:hidden">
        <div style="position:absolute;inset:0;width:68%;background:linear-gradient(90deg,#3d8b4f,#f4d35e,#d8473a)"></div>
        <div style="position:absolute;right:28px;top:5px;font-weight:800;font-size:24px">Chamán goblin · Escarcha ❄</div>
      </div>
      {foot(5)}
    </section>''')
    # 6 · Power-ups
    s.append(f'''<section class="slide">
      <div class="kicker">Potenciadores</div>
      <h2>Los potenciadores son críticos</h2>
      <div class="row" style="margin-top:20px">
        <div class="col" style="flex:1.35">
          <table>
            <tr><th>Potenciador</th><th>Se crea con</th><th>Limpia</th></tr>
            <tr><td><b>Filo</b></td><td>4 en línea</td><td>Su fila o su columna</td></tr>
            <tr><td><b>Estallido</b></td><td>L, T o cruz</td><td>Un rombo de 21 casillas</td></tr>
            <tr><td><b>Halcón</b></td><td>Cuadrado de 2×2</td><td>Su cruz, y vuela a un objetivo</td></tr>
            <tr><td><b>Dado del Destino</b></td><td>5 en línea</td><td>Todas las gemas de un tipo</td></tr>
          </table>
          <p style="margin-top:26px">Cada potenciador lleva el tipo de la gema que lo creó y, al activarse, hace su acción <b>como crítico</b>:
          impacto automático con los dados de daño doblados, curas dobles, guardia doble… El de Maná lanza gratis la habilidad de firma.</p>
        </div>
        <div class="col card" style="text-align:center;align-self:flex-start">
          <div style="display:flex;justify-content:center">{d20(20, 190, "#f0c030")}</div>
          <h3 style="margin-top:16px">Dado del Destino</h3>
          <p>Un d20 dorado. Cambiado con una gema, hace desaparecer todas las de ese tipo y su acción se resuelve como <b>veinte natural contra todos</b>.</p>
        </div>
      </div>
      {foot(6)}
    </section>''')
    # 7 · Dice log
    s.append(f'''<section class="slide">
      <div class="row" style="gap:70px">
        <div style="flex:0.8">
          <div class="kicker">Dados a la vista</div>
          <h2>Así se lee un combate</h2>
          <p>Bosque de Musgoviejo. Ulf (14 PG, CA 13) contra dos goblins y un chamán que prepara Escarcha.</p>
          <p class="muted">Ningún número sale de la nada: cada cifra viene de una tabla de reglas y queda en el registro de tiradas.</p>
          <div style="display:flex;gap:16px;margin-top:30px">{d20(16, 100)}{d20(6, 100, "#e6dccb")}{d20(20, 100, "#f0c030")}</div>
        </div>
        <div class="col log">
          <div><b>Iniciativa</b> · Ulf d20 (12) + 1 = 13 · Goblin A 16 · Chamán 11</div><br>
          <div><b>Espada</b> · d20 (11) + 5 = 16 contra CA 12 → <i>impacto</i></div>
          <div>&nbsp;&nbsp;1d12 (5) + 3 = 8 · <i>el chamán cae</i></div><br>
          <div><b>Guardia</b> · cascada de 3 Escudos · una carga</div><br>
          <div><b>Goblin A · Cimitarra</b> · desventaja: d20 (17, <u>6</u>) + 4 = 10</div>
          <div>&nbsp;&nbsp;contra CA 13 → <i>falla</i> · «¡Ja! Ni con dados cargados»</div><br>
          <div><b>Filo de Espada</b> · crítico automático</div>
          <div>&nbsp;&nbsp;2d12 (9, 4) + 3 + 2 = 18 · <i>Goblin A cae</i></div><br>
          <div><b>Espada</b> · d20 (<b>20</b>) → <i>crítico natural</i> · golpe de gracia</div>
        </div>
      </div>
      {foot(7)}
    </section>''')
    # 8 · Falling
    s.append(f'''<section class="slide dark">
      <div class="kicker">Caer no es perder</div>
      <h2 style="color:#fff3cf">A 0 PG, el combate sigue</h2>
      <div class="row" style="margin-top:30px">
        <div class="col card"><h3>Salvaciones contra muerte</h3><p>Cada asalto, un d20 a la vista: tres éxitos te estabilizan, un 20 natural te levanta. Los enemigos esperan.</p></div>
        <div class="col card"><h3>Una línea de Pociones</h3><p>Como en la mesa: cualquier curación a 0 PG te pone en pie. La salida está en el tablero.</p></div>
        <div class="col card"><h3>«No, no, así no fue…»</h3><p>Si caes del todo, Cosme, el bardo que narra tu historia, la cuenta otra vez. Reintentas sin perder oro, experiencia ni botín.</p></div>
      </div>
      <p class="big-quote" style="margin-top:70px;color:#f4d35e">Tensión de la buena, sin castigo real.</p>
      {foot(8)}
    </section>''')
    # 9 · Heroes
    heroes = [("Ulf", "Bárbaro humano del norte", "Bonachón, ruidoso y comilón. Daño bruto y aguante.", "espada", True),
              ("Hildur", "Valquiria paladina", "Solemne, con un humor seco que nadie espera. Defensa, curas y castigos.", "escudo", False),
              ("Theobald", "Mago humano", "Anciano bromista y despistado, calvo como una bola de billar. Conjuros de área.", "mana", False),
              ("Elowen", "Elfa exploradora", "Irónica e impaciente con los humanos. Arco, marcas y su halcón.", "estrella", False)]
    cards = []
    for name, cls, text, g, has_art in heroes:
        art = ('<img src="img/ulf_arena.png" style="height:330px">' if has_art else
               f'<div style="height:330px;display:flex;align-items:center;justify-content:center;flex-direction:column;gap:14px">{gem(g, 120)}'
               '<span class="muted" style="font-size:19px">Arte tras validar el pipeline</span></div>')
        cards.append(f'''<div class="card" style="flex:1;text-align:center;padding:26px 22px">{art}
          <h3 style="margin-top:14px">{name}</h3><div class="tag" style="font-size:16px">{cls}</div>
          <p style="font-size:23px;margin-top:14px">{text}</p></div>''')
    s.append(f'''<section class="slide">
      <div class="kicker">Los héroes</div>
      <h2>Cuatro arquetipos, un solo héroe por partida</h2>
      <div class="row" style="gap:28px;margin-top:10px">{"".join(cards)}</div>
      {foot(9)}
    </section>''')
    # 10 · Levelling
    s.append(f'''<section class="slide">
      <div class="kicker">Progresión</div>
      <h2>Subir de nivel cambia el tablero</h2>
      <table style="margin-top:14px">
        <tr><th style="width:110px">Nivel</th><th>Lo que gana Ulf</th><th>Lo que gana cada héroe</th></tr>
        <tr><td><b>1</b></td><td>Runa de <b>Furia</b>: mitad de daño físico y +2 al daño durante dos asaltos</td><td>Su habilidad de firma y su rasgo de clase</td></tr>
        <tr><td><b>2</b></td><td><b>Ataque temerario</b>: ventaja para ti y para ellos</td><td>Una runa o pasiva que cambia una gema</td></tr>
        <tr><td><b>3</b></td><td>Senda del <b>Berserker</b> o del <b>Oso</b></td><td>Subclase: dos por héroe</td></tr>
        <tr><td><b>4</b></td><td>Mejora de característica o dote</td><td>Duro, Alerta, Afortunado, Curandero…</td></tr>
        <tr><td><b>5</b></td><td><b>Ataque extra</b>: cada grupo de Espadas tira dos ataques</td><td>Ataque extra o Bola de fuego (ocho d6 rodando)</td></tr>
      </table>
      <p style="margin-top:28px" class="muted">Umbrales de experiencia de la quinta edición (300, 900, 2.700, 6.500). Huecos de runa: dos a nivel 1, tres a nivel 3, cuatro a nivel 5. Reasignar es gratis en la capilla.</p>
      {foot(10)}
    </section>''')
    # 11 · World
    s.append(f'''<section class="slide dark">
      <div class="row" style="gap:80px">
        <div class="col" style="flex:1.2">
          <div class="kicker">El mundo</div>
          <h2 style="color:#fff3cf">Valdetrébol ha perdido la suerte</h2>
          <p>El valle siempre tuvo buena estrella gracias al <b>Trébol de Cuatro Hojas</b> de su altar. <b>Morduk el Bizco</b>, señor de la guerra hobgoblin,
          tahúr y tramposo, con un dado de cristal por ojo, lo ha robado y ha repartido las hojas entre sus lugartenientes.</p>
          <p>La suerte robada es lo que les permite <b>hacer trampas en el tablero</b>: hielo, telarañas, bombas, podredumbre. Sin trébol, las vacas no dan leche y la cerveza se agria.</p>
          <p class="muted">Sin dioses ni capas por encima de la historia: se juega la historia del héroe.</p>
        </div>
        <div class="col">
          <div class="card" style="margin-bottom:22px"><h3>Brunilda</h3><p>Posadera enana. Ganó la Posada del Último Dado apostando su último dado.</p></div>
          <div class="card" style="margin-bottom:22px"><h3>Cosme</h3><p>Bardo y narrador: convierte tus hazañas en baladas.</p></div>
          <div class="card"><h3>Morduk el Bizco</h3><p>El villano. Repite tus 20 naturales con sus dados cargados.</p></div>
        </div>
      </div>
      {foot(11)}
    </section>''')
    # 12 · Act I
    s.append(f'''<section class="slide">
      <div class="kicker">Acto I · versión 1.0</div>
      <h2>Cinco capítulos: cuatro hojas y el tallo</h2>
      <table>
        <tr><th>Cap.</th><th>Lugar</th><th>Lo que enseña</th><th>Jefe</th></tr>
        <tr><td>1</td><td><b>Bosque de Musgoviejo</b></td><td>Combate básico, guardia, curas, telaraña</td><td>Rasca, cabecilla goblin</td></tr>
        <tr><td>2</td><td><b>Minas de Pedernal</b></td><td>Bombas con cuenta atrás, rescatar mineros</td><td>Chispa, ingeniera kobold</td></tr>
        <tr><td>3</td><td><b>Ciénaga Gris</b></td><td>Venenos y maleficios sobre las gemas</td><td>Malva, la bruja (acaba de aliada)</td></tr>
        <tr><td>4</td><td><b>Cripta del Barón Ulmo</b></td><td>Podredumbre que se extiende, invocaciones</td><td>Sepulcro, el nigromante</td></tr>
        <tr><td>5</td><td><b>Peñasco Torcido</b></td><td>Dados cargados que repiten tus críticos</td><td>Morduk el Bizco</td></tr>
      </table>
      <p style="margin-top:28px">Unas cinco horas de historia, niveles del 1 al 5, español e inglés, voces en los momentos clave. Al final, Morduk confiesa que perdió el trébol a los dados con alguien peor: el gancho del Acto II.</p>
      {foot(12)}
    </section>''')
    # 13 · Base and expeditions
    s.append(f'''<section class="slide">
      <div class="kicker">Estructura</div>
      <h2>La posada y las expediciones</h2>
      <div class="row" style="margin-top:20px">
        <div class="col card"><h3>La Posada del Último Dado</h3><ul style="padding-left:26px">
          <li>Empieza medio quemada; se reconstruye con oro, sin esperas.</li><li>Herrería, alquimia, capilla, tablón de encargos y sala de trofeos.</li>
          <li>Cada mejora cambia la ilustración de la plaza.</li></ul></div>
        <div class="col card"><h3>Expediciones</h3><ul style="padding-left:26px">
          <li>Rutas de cinco a nueve escenas: combates, élites, sucesos con tirada, hogueras, cofres y el jefe.</li>
          <li>Pruebas de habilidad: los niveles de Dulce Voltaje, como forzar cerraduras o rescatar mineros.</li></ul></div>
        <div class="col card"><h3>El Sótano sin Fondo</h3><ul style="padding-left:26px">
          <li>Brunilda excavó demasiado: una mazmorra infinita bajo la bodega.</li><li>Pisos generados, jefe cada diez, puntos de control.</li>
          <li>Bestiario, baladas, trofeos y dados cosméticos.</li></ul></div>
      </div>
      {foot(13)}
    </section>''')
    # 14 · Ethics
    s.append(f'''<section class="slide dark">
      <div class="kicker">Ética</div>
      <h2 style="color:#fff3cf">Gratis de verdad</h2>
      <div style="display:grid;grid-template-columns:1fr 1fr;gap:26px 60px;margin-top:30px">
        <p>· Sin anuncios, compras ni monedas premium.</p><p>· Sin energía, vidas, esperas ni premios por entrar cada día.</p>
        <p>· El APK no pide ningún permiso, tampoco el de Internet.</p><p>· Nunca se pierde progreso: ni muerte permanente ni pérdida de objetos.</p>
        <p>· Botín fijo y conocido: nada de cajas con probabilidades.</p><p>· Los dados cosméticos cambian el aspecto, nunca la suerte.</p>
      </div>
      <p class="big-quote" style="margin-top:60px;color:#f4d35e">La misma filosofía que Notrunner: se progresa solo jugando.</p>
      {foot(14)}
    </section>''')
    # 15 · Art pipeline
    steps = [("ulf_dibujo.png", "1. Diseño", "FLUX.2 klein en ComfyUI. Primer diseño, con contorno.", "~40 s"),
             ("ulf_render.png", "2. Diseño sin contorno", "El mismo personaje como render 3D, todo mirando a cámara.", "~40 s"),
             ("ulf_malla.png", "3. Malla 3D", "Hunyuan3D 2.1 en la RX 6700 XT, en local.", "~5 min"),
             ("ulf_arena.png", "4. Sprite de la arena", "Blender: color proyectado, una banda de sombra y contorno de silueta.", "~20 s")]
    cells = "".join(f'''<div class="col" style="text-align:center"><div style="height:470px;display:flex;align-items:flex-end;justify-content:center">
        <img src="img/{img}" style="max-height:460px;max-width:330px"></div><h3 style="margin-top:20px;font-size:30px">{t}</h3>
        <p style="font-size:22px;margin:6px 0">{d}</p><span class="tag" style="font-size:16px">{tm}</span></div>''' for img, t, d, tm in steps)
    s.append(f'''<section class="slide">
      <div class="kicker">Arte · prueba de concepto en marcha</div>
      <h2>Del diseño al sprite, todo en local</h2>
      <div class="row" style="gap:30px;margin-top:10px">{cells}</div>
      <p class="muted" style="margin-top:22px;font-size:24px">Validado el 2 de diciembre de 2026 con Ulf. Siguiente: esqueleto, animaciones a 12 fps y la arena en Godot.</p>
      {foot(15)}
    </section>''')
    # 16 · Tech
    s.append(f'''<section class="slide">
      <div class="kicker">Tecnología</div>
      <h2>Un motor que ya funciona</h2>
      <div class="row" style="margin-top:20px">
        <div class="col card"><h3>Lo que se reaprovecha</h3><ul style="padding-left:26px">
          <li>El tablero de Dulce Voltaje: puro, determinista y probado.</li><li>Su generador de niveles infinitos y su bot de calibración.</li>
          <li>Textos, exportación sin permisos, versión web y de escritorio.</li></ul></div>
        <div class="col card"><h3>Lo que se construye</h3><ul style="padding-left:26px">
          <li>El combate en tiempo real sobre el tablero.</li><li>Reglas de rol en clases puras, con tiradas registradas.</li>
          <li>Dados en 3D con el mismo sombreado que los personajes.</li></ul></div>
        <div class="col card"><h3>Plataformas</h3><ul style="padding-left:26px">
          <li>Godot 4.7.</li><li>Android en vertical, para cualquier teléfono.</li><li>Demo web en itch y versión de escritorio.</li></ul></div>
      </div>
      <p style="margin-top:34px">El bot juega con perfiles de tiempo de pensar (rápido, medio, lento, tranquilo) para calibrar que cada combate sea justo.</p>
      {foot(16)}
    </section>''')
    # 17 · Plan
    plan = [("P0", "La tubería", "Ulf, un goblin, las gemas y un d20 por el pipeline real", "en curso"),
            ("P1", "Primer golpe", "Tablero 8×8 y combate en tiempo real con dados", ""),
            ("P2", "Cuatro héroes", "Runas, potenciadores críticos, grupos, modo tranquilo", ""),
            ("P3", "La posada", "Base, capítulo 1 completo, tienda y guardado", ""),
            ("P4", "Subir de nivel", "Niveles 1–5, subclases, jefes con fases", ""),
            ("P5", "Acto I", "Capítulos 2–5, voces, música y final", ""),
            ("P6", "El Sótano sin Fondo", "Mazmorra infinita y colección", ""),
            ("P7", "Publicación", "Pase bilingüe, accesibilidad, tiendas: 1.0", "")]
    items = "".join(f'''<div style="display:flex;gap:22px;align-items:baseline;padding:13px 0;border-bottom:2px solid rgba(43,34,54,.12)">
        <span class="num" style="font-size:40px;width:90px">{p}</span><b style="font-size:29px;width:330px">{n}</b><span style="font-size:26px;flex:1">{d}</span>
        {f'<span class="tag" style="background:#3d8b4f">{st}</span>' if st else ''}</div>''' for p, n, d, st in plan)
    s.append(f'''<section class="slide">
      <div class="kicker">Plan</div>
      <h2>Jugable y vistoso desde el primer prototipo</h2>
      <div style="margin-top:10px">{items}</div>
      {foot(17)}
    </section>''')
    # 18 · Close
    s.append(f'''<section class="slide dark" style="display:flex;align-items:center;justify-content:center;text-align:center">
      <div><div style="display:flex;justify-content:center;margin-bottom:30px">{d20(20, 180, "#f0c030")}</div>
      <h1 style="color:#fff3cf">Rune &amp; Roll</h1>
      <p class="lead" style="margin:30px auto 0;color:#f6efe0">¿Una tirada más?</p></div>
    </section>''')
    return s


def main():
    html = ("<!doctype html><html lang='es'><head><meta charset='utf-8'><title>Rune &amp; Roll · Documento de concepto</title>"
            f"<style>{CSS}</style></head><body>" + "\n".join(slides()) + "</body></html>")
    path = os.path.join(OUT, "index.html")
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(html)
    pdf = os.path.join(OUT, "RuneAndRoll_concepto.pdf")
    subprocess.run(["chromium", "--headless", "--no-sandbox", "--disable-gpu", "--no-pdf-header-footer",
                    "--virtual-time-budget=4000", f"--print-to-pdf={pdf}", "file://" + path],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print(pdf)


if __name__ == "__main__":
    main()
