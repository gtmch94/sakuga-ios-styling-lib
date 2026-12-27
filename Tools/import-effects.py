"""Run from package root with the sakuga-vfx checkout next to it."""
import json, re
from pathlib import Path
source = Path('../sakuga-vfx/core.js').read_text()
folder = Path('Sources/SakugaSwift/Resources/FX')
words = json.loads(source.split('const WORDS = ')[1].split(';\n')[0])
def part(a,b): return source[source.index(a):source.index(b)]
# Keep upstream geometry, spring integration, quantization and particle lifetimes.
engine = part('const TAU','const VARS') + part('function blob(', 'const shapes = {}') + part('function sfx(', '// ───────── for components')
engine = engine.replace('if (!word(name))', 'if (!WORDS[name])')
sizes = {name:[w,h,i] for i,(name,(w,h,_)) in enumerate(words.items())}
(folder/'Geometry.js').write_text('// Derived from Sakuga VFX core.js, Justin Finkelman (MIT, see Original/LICENSE)\nconst WORDS='+json.dumps(sizes)+';\n'+engine)
def path(d):
    assert set(re.findall('[a-zA-Z]',d)) <= set('MLCZ')
    return [dict(M=1,L=2,C=3,Z=4)[v] if v in 'MLCZ' else float(v) for v in re.findall(r'[MLCZ]|-?[\d.]+',d)]
(folder/'Lettering.json').write_text(json.dumps([path(d) for w,h,d in words.values()],separators=(',',':')))

# The progress painter is defined in its component, outside the shared library.
source=Path('../sakuga-vfx/progress/progress.js').read_text()
setup=part('    this.lobes =', '    this.box.addEventListener')
# Keep the setter and frame loop with the painter. The DOM is replaced by the
# measured track bounds and a sample read by SwiftUI on the same display tick.
def replace_once(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f'Upstream progress changed. Review {old!r} before importing.')
    return text.replace(old, new)

setter = part('  set(n, instant)', '  setup()')
paint = part('  paint(tt, dt)', '  frame(dt)')
paint = replace_once(paint, 'if (!this.vis) return; const g = fx.g, P = fx.P, b = at(this.bar)', 'const b = this.bar')
# Inline is a position indicator. Keep the moving cloud and trail but leave
# the space above and below the track free of lettering and completion artwork.
paint = replace_once(paint, '    const reach =', '    if (!this.inline) {\n    const reach =')
paint = replace_once(paint, '    this.size.to = done ||', '    }\n    this.size.to = done || (this.inline && p >= this.goal) ||')
paint = replace_once(paint, '    this.ck.to =', '    if (this.inline) return;\n    this.ck.to =')
advance = part('    const was = this.p;', '    const n = this.doneAt')
advance = replace_once(advance, 'at(this.bar)', 'this.bar')
advance = replace_once(advance, 'if (!this.said', 'if (!this.inline && !this.said')
advance = replace_once(advance, 'if (this.vis) { burst', 'if (!this.inline) { burst')
advance = replace_once(advance, " this.emit('sakuga:done');", '')
advance = replace_once(advance, ' else if (demo && this.doneAt && this.t - this.doneAt > 3.6) this.reset();', '')
assert not any(token in advance + paint for token in ['this.box', 'this.getAttribute', 'fx.', 'demo'])
with (folder/'Geometry.js').open('a') as f:
    f.write(part('const LOBES =','class SakugaProgress'))
    f.write('''class ProgressPainter {
  constructor(width, inline, start) {
    this.bar = {x:0, y:0, w:width, h:38};
    this.inline = inline; this.back = behind; this.vis = true;
    this.p = this.goal = start; this.t = this.acc = this.spd = 0;
    this.clear();
'''+setup+'  }\n'+setter+paint+'''  advance(dt) {
    this.t += dt;
'''+advance+'''    const n = this.doneAt ? 100 : Math.floor(this.p * 100);
    if (n !== this.lastPct && n % 5 === 0 && !this.doneAt) this.tag.x = 1.1;
    this.lastPct = n;
    this.tagScale = this.tag.step(dt);
  }
}
''')
