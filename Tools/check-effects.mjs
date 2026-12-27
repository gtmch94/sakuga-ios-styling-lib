// Test every display list with a fixed random seed and irregular display intervals.
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const source=['Geometry','Recorder','Cues'].map(file=>readFileSync(new URL('../Sources/SakugaSwift/Resources/FX/'+file+'.js',import.meta.url),'utf8')).join('\n');
const scene=new Function(source+';return {frame,cue}');
let seed=373;
Math.random=()=>((seed=Math.imul(1664525,seed)+1013904223>>>0)/4294967296);
const count=[0,2,2,6,0,4,6,8,5,0,0,2,2,1,2,3,1,5,8];
function verify(data,start,end){
  let depth=0,i=start;
  while(i<end){
    const op=data[i++];
    assert(Number.isInteger(op)&&op>0&&op<=19,'unknown drawing opcode '+op);
    if(op===17)assert(data[i+3]<20000, "unbounded cel shading");
    if(op===9) depth++;
    if(op===10) depth--;
    assert(depth>=0);
    i+=op===19?7+data[i+6]:count[op];
  }
  assert.equal(depth,0);assert.equal(i,end);
}
const cues=[...source.matchAll(/case '([^']+)':/g)].map(m=>m[1]);
for(const name of cues){
  const {cue,frame}=scene();
  let appeared=false;
  if(name==='progress') cue(name,280,0,.4,0);
  else if(name==='agent') cue(name,176,0,0,0,'done');
  else cue(name,0,0,name==='otp'?4:name==='button'?132:name==='unroll'||name==='roll'?140:5,70,'Build complete');
  for(let n=0;n<128;n++){
    const data=frame(n%3===0?.032:.014);
    assert(data.every(Number.isFinite),name);
    verify(data,1,1+data[0]);verify(data,1+data[0],data.length);
    appeared ||= data.length>1;
    if(n===45 && name==="progress")cue("progress",280,0,1,.4);
    if(n===127 && name!=="progress")assert.equal(data.length,1,name+' did not settle');
  }
  assert(appeared,name+' was blank');
}
console.log('Passed '+cues.length+' effect sequences');

// Exercise fast reversals, successive hits, and concurrent front/back particles.
const patterns = [
  [['drag',-85,0,3],['drag',-30,0,4],['drag',-55,0,-4],['release',-100,0,-4,1]],
  [['progress',280,0,0,0],['progress',280,0,.4,0],['progress',280,0,1,.4],['progress',280,0,0,1]],
  [['step',0,0,1,4],['step',0,0,-1,5]],
  [['press'],['button',0,0,132],['press'],['button',0,0,132]],
  [['otp',-90,0,1],['otp',-30,0,2],['otp',30,0,3],['otp',90,0,4]],
  [['incoming',0,-25,0,0,'Build complete'],['dismiss',0,-25,-118,0,'Build complete']],
  [['radio'],['puff'],['radio'],['puff']],
];
for(const pattern of patterns){
  const {frame,cue}=scene();
  for(let i=0;i<200;i++){
    if(i%6===0 && pattern[i/6])cue(...pattern[i/6]);
    const data=frame(i%4===0?.0001:1/60);
    assert(data.every(Number.isFinite));
    verify(data,1,1+data[0]);verify(data,1+data[0],data.length);
  }
}
console.log('Passed '+patterns.length+' repeated interaction checks');

// A valid display list can still render a target jump. Check each presentation
// sample and the actual rear burst independently of the artwork's random seed.
for (const inline of [false, true]) {
  const {frame, cue} = scene();
  let p = 0, bursts = 0, rear = false;
  const step = (goal, frames) => {
    cue('progress', inline ? 1530 : 280, 0, goal, p, inline ? 'inline' : '');
    if (goal < p - .001) p = goal;
    let data;
    for (let i = 0; i < frames; i++) {
      const elapsed = [.013, .018, .05][i % 3];
      const dt = Math.min(.034, elapsed);
      p = Math.min(goal, p + dt * Math.max(.12, Math.min(.9, 3 * (goal - p))));
      data = frame(elapsed);
      assert(Math.abs(data.fraction - p) < 1e-9, 'fill and reference diverged');
      assert(Number.isFinite(data.tagScale));
      if (data[0] > 0 && !rear) {
        assert.equal(p, 1, 'premature completion');
        bursts++;
      }
      rear = data[0] > 0;
      verify(data,1,1+data[0]); verify(data,1+data[0],data.length);
    }
    return data;
  };
  step(.8, 12);
  step(.1, 1);
  step(.5, 80);
  step(1, 120);
  step(1, 40);
  step(.25, 1);
  const end = step(1, 180);
  assert.equal(bursts, inline ? 0 : 2);
  assert.equal(end.settled, inline);
  if (inline) assert.equal(end.length, 3, 'only the empty painter save/restore should remain');
  assert.equal(step(0, 180).settled, true, 'empty progress must release its clock');
}
console.log('Passed regular and inline progress timing, interruption, replay and idle checks');

// Isolate each release effect, including delayed rings, shards and accent marks.
// Compare the default path to an empty exclusion list using the same random seed.
const buttonParts = ['burst','shards','smoke','lettering','accentMarks'];
function buttonFrames(off) {
  seed = 44;
  const {cue,frame} = scene();
  cue('button',0,0,152,0,'',off);
  return Array.from({length:114}, () => Array.from(frame(1/60)));
}
assert.deepEqual(buttonFrames(undefined),buttonFrames([]));
assert(buttonFrames(buttonParts).every(f=>f.length===1));
for (const part of buttonParts) {
  const frames = buttonFrames(buttonParts.filter(name=>name!==part));
  assert(frames[1].length>1, part+' missing');
  assert(frames.at(-1).length===1, part+' never stopped');
  if (part==='smoke') assert(frames[65].length>1, 'missing delayed smoke');
  if (part==='burst') assert(frames[1][0]>0, 'missing background burst');
}
console.log('Passed default, all-off and five independent button artwork checks');

// Verify actual display-list shapes at the source transition boundaries.
for (const mode of ['', 'inline']) {
  for (const d of [-1, 1]) {
    const {cue,frame} = scene();
    cue('segment', -52*d, 56*d, 118, 92, mode);
    const seen = new Set();
    let sample;
    for (let i=1; i<=170; i++) {
      sample = frame(.01);
      const phase = i<8?0:i<18?1:2;
      assert.equal(sample.segmentPhase,phase);
      seen.add(phase);
      const thumb = sample.slice(1,1+sample[0]);
      if (i===3) assert(thumb.includes(5),'pointed launch must use quadratic curves');
      if (i===11) {
        for(const ink of [0xe3e0ff,0xc5c0ff,0x9892f7]) assert(thumb.includes(ink),'missing trail');
      }
      if (i===18) assert(Math.sign(thumb[5])===d && Math.abs(thumb[5])>.1,'missing directional tilt');
      if (i===43) assert(sample.length>sample[0]+1,'missing lock sparkle');
      verify(sample,1,1+sample[0]); verify(sample,1+sample[0],sample.length);
    }
    assert.equal(seen.size,3);
    assert.equal(sample.length,1,'selector did not settle');
  }
}
console.log('Passed launch, trails, tilt, sparkles and settle in both directions and layouts');

// Compare against the original stepper's displacements and integration, including
// a reversal while the previous springs still have velocity.
for (const inline of [0,1]) for (const side of [-1,1]) {
  const {cue,frame} = scene();
  const springs = [[1,480,16],[0,300,12],[0,520,18]].map(([to,k,d])=>({to,k,d,v:0}));
  for (const dir of [1,-1]) {
    cue('step',side*dir*66,inline,dir,0,dir>0?'09,10':'10,09');
    [springs[0].x,springs[1].x,springs[2].x]=[.84,dir*3.8,dir*14];
    for (let i=0;i<(dir>0?5:110);i++) {
      const dt=[.008,.016,.027,.012,.019][i%5], sample=frame(dt);
      verify(sample,1,1+sample[0]); verify(sample,1+sample[0],sample.length);
      for (const s of springs) {
        const n=Math.ceil(dt/.008), h=dt/n;
        for (let j=0;j<n;j++) {
          s.v+=(-s.k*(s.x-s.to)-s.d*s.v)*h;
          s.x+=s.v*h;
        }
      }
      if(i<5) {
        assert(Math.abs(sample.stepScale-springs[0].x)<1e-6);
        assert(Math.abs(sample.stepTilt-springs[1].x)<1e-6);
        assert(Math.abs(sample.stepDigit-springs[2].x)<1e-6);
        assert.equal(Math.sign(sample.stepHit),dir);
      }
      if (i===4) {
        assert(sample.includes(0xff5fa8),'missing hot pink wedges');
        assert(sample.includes(0x9590f5),'missing fifth digit ghost');
      }
      if (i===109) {
        assert.equal(sample.length,1);
        assert.deepEqual([sample.stepScale,sample.stepTilt,sample.stepDigit,Math.abs(sample.stepHit)],[1,0,0,0]);
      }
    }
  }
}
console.log('Passed stepper springs, wedges, digit ghosts, reversal and settle');

// The focused input and its dust must share a clock, including after editing.
{
  const {cue,frame} = scene();
  cue('inputFocus', 109, -30);
  const focus=frame(.01);
  assert(focus.inputScale>1 && focus.inputScale<1.04);
  assert(focus.length>1);
  for(let i=0;i<80;i++) frame(.016);
  cue('input',-58,10);
  const edit=frame(.01);
  assert(edit.inputScale<1 && edit.inputScale>.985);
  assert(edit.length>1);
  for(let i=0;i<90;i++) frame(.016);
  const rest=frame(.016);
  assert.equal(rest.inputScale,1);
  assert.equal(rest.length,1);
}
console.log('Passed input focus, typing and settling');

// The folding card must follow the web seam, billow, cascade and settle beats.
// Cover the fixed reference and a tall, wider body like a real settings screen.
for (const [width,header,body,style] of [[256,48,122,''],[402,60,264,'inline']]) {
  const {cue,frame}=scene();
  cue('accordion',width,header,body,-1,style);
  let sample;
  for(let i=1;i<=180;i++) {
    sample=frame(.01);
    verify(sample,1,1+sample[0]);verify(sample,1+sample[0],sample.length);
    assert(sample.every(Number.isFinite));
    assert(Math.abs(sample.foldAge-i*.01)<1e-6);
    if(i===8) {
      assert.equal(sample.foldAngle,-90);
      assert.equal(sample.foldHeight,16);
      assert.equal(sample.foldCrack,1);
      assert(sample.length>1,'missing opening seam effects');
    }
    if(i===13) {
      assert(sample.foldHeight>body*.85 && sample.foldPitch<0);
      assert(sample.foldBow>1 && sample.includes(0xff5fa8),'missing fold or pink wedges');
    }
    if(i===30) assert(sample.length>1,'missing cascade');
    if(i===59) assert(sample.includes(0xff5fa8),'missing delayed sparkle');
  }
  assert(Math.abs(sample.foldHeight-body)<.01);
  assert(Math.abs(sample.foldAngle-180)<.005);
  assert.equal(sample.length,1);
  for(const from of [16,body]) {
    const close=scene();
    close.cue('accordion',width,header,body,from,style);
    const first=close.frame(.01);
    assert(first.foldHeight<from && first.foldHeight>0 && first.length>1);
    for(let i=0;i<175;i++) sample=close.frame(.01);
    assert(sample.foldHeight<.01 && Math.abs(sample.foldAngle)<.005);
    assert.equal(sample.length,1);
  }
}
console.log('Passed accordion crack, whip, cascade, sparkle and interrupted close');

for (const fps of [30, 60, 120]) {
  const {cue, frame} = scene();
  const dt = 1/fps;
  cue("refresh", 0, 0, 0, 0, "preview");
  let top = 0;
  for (let i=0; i<Math.round(.34*fps); i++) {
    const data = frame(dt);
    top = Math.max(top, data.stretch);
    assert.equal(data.length,1,"preview emitted before release");
  }
  assert(top>90 && top<104,"pull overshoot");
  cue("refresh",0,0,0,128);
  let minimum=0, maximum=0, spark=false;
  for (let i=0; i<fps*2; i++) {
    const data=frame(dt);
    if(i===0) assert(data.stretch>45 && data.recoil>0 && data.length>1,"lost release");
    minimum=Math.min(minimum,data.recoil);
    maximum=Math.max(maximum,data.recoil);
    if(i===Math.floor(fps*.65)) spark=data.length>1;
    if(i===fps*2-1) assert(data.stretch<.01 && Math.abs(data.recoil)<.01 && data.length===1);
  }
  assert(minimum < -4 && maximum > 3 && spark,"missing edge rebound or glint");
  const cancel=scene();
  cancel.cue("refresh",0,0,34,128,"cancel");
  for(let i=0;i<fps;i++) assert.equal(cancel.frame(dt).length,1,"cancel emitted a splash");
}
console.log("Passed pull preview, release, recoil, glint and cancelled drag");

for (const [fps,scale] of [[30,1],[60,1],[120,1],[60,.32]]) {
  const {cue,frame} = scene();
  function run(state, duration) {
    cue('agent',scale<1 ? 148 : 176,scale,0,0,state);
    const samples=[];
    for(let i=0;i<Math.round(duration*fps);i++){
      const value=frame(1/fps);
      assert([value.agentX,value.agentY,value.agentAngle].every(Number.isFinite),state);
      verify(value,1,1+value[0]);verify(value,1+value[0],value.length);
      samples.push(value);
    }
    return samples;
  }
  const idle=run('idle',.15);
  assert(idle.every(f=>f.length===1 && f.agentAngle===0 && f.agentX===1));
  const rocks=run('thinking',2.5);
  assert(rocks[0].agentY<1 && rocks[0][0]>0 && rocks[0].length>1+rocks[0][0]);
  assert(rocks.at(-1).length>1,'rocks stopped at scene timeout');
  const bolt=run('tool',1.25);
  assert(bolt[0].agentAngle<0 && bolt[0].agentX>1 && bolt[0].length>1);
  const writing=run('streaming',2.5);
  assert(Math.abs(writing.at(-1).agentAngle+9.5)<.02 && writing.at(-1).length>1);
  const done=run('done',2.4);
  assert(done[0].agentY<1 && done[0].agentX>1 && done[0][0]>0);
  assert(done[Math.round(.8*fps)].length>1);
  assert(done.at(-1).length===1 && done.at(-1).agentAngle===0);
  run('thinking',.06);run('streaming',.09);run('tool',.03);
  assert(run('idle',2).at(-1).length===1);
}
console.log('Passed status layers, continuous work, turn interruption and completion');

for (const fps of [30,60,120]) {
  for (const dir of [-1,1]) {
    const {cue,frame}=scene();
    const dt=1/fps;
    cue('swipe',dir*39,158,dir,210,'return');
    let bounced=false;
    for(let i=0;i<fps;i++){
      const v=frame(dt);
      assert(v.deckFly===0 && v.length===1,'a cancelled drag launched');
      bounced ||= v.deckX*dir<0;
    }
    assert(bounced && frame(dt).deckX===0,'cancel did not spring back');
    cue('swipe',dir*76,158,dir,210);
    let travel=0, landed=false;
    for(let i=0;i<fps*1.5;i++) {
      const v=frame(dt);
      verify(v,1,1+v[0]);verify(v,1+v[0],v.length);
      assert([v.deckX,v.deckSX,v.deckSY,v.deckP,v.deckShrink].every(Number.isFinite));
      if(i===0) assert(v.deckX*dir<0 && v[0]>0 && v.length>1+v[0]);
      assert(v.deckP>=travel && v.deckShrink<=1);
      travel=v.deckP;
      if((i+1)*dt<.239) assert(v.deckFly===dir && v.deckStart===dir*76);
      if((i+1)*dt>.241) assert.equal(v.deckFly,0);
      landed ||= v.deckX*dir>0 && v.deckSX>1;
      if(i===fps*1.5-1) assert(v.length===1 && v.deckX===0 && v.deckSX===1);
    }
    assert(landed,'no incoming overshoot');
    cue('swipe',0,166,dir,340,'inline');frame(dt);
    cue('swipe',0,166,-dir,340,'inline');
    assert.equal(frame(dt).deckFly,-dir,'reversal kept old face');
  }
}
console.log('Passed deck cancellation, both launches, arrival springs, reversal and settle');

for (const fps of [30,60,120]) for (const dir of [-1,1]) {
  const {cue,frame}=scene(), dt=1/fps;
  cue('tabs',-dir*100,dir*80,84,104,'38');
  let expanded=false, landed=false, lifted=false;
  for(let i=0;i<fps*1.5;i++){
    const f=frame(dt);
    assert([f.tabLeft,f.tabWidth,f.tabLift].every(Number.isFinite));
    expanded ||= f.tabWidth>114;
    if(f.length>1) landed=true;
    if(landed && f.tabLift < -3) lifted=true;
    if(i===fps*1.5-1) {
      assert(Math.abs(f.tabLeft-dir*80)<.01 && Math.abs(f.tabWidth-104)<.01);
      assert(Math.abs(f.tabLift)<.01 && f.length===1);
    }
  }
  assert(expanded && landed && lifted);
  cue('tabs',dir*80,-dir*100,104,84,'38');
  const start=frame(dt);
  cue('tabs',-dir*100,dir*20,84,74,'38');
  const reverse=frame(dt);
  assert(Math.abs(reverse.tabLeft-start.tabLeft)<100,'jumped to interrupted destination');
  for(let i=0;i<fps*1.5;i++)frame(dt);
  assert(Math.abs(frame(dt).tabLeft-dir*20)<.01);
}
console.log('Passed tab slide, stretch, landing, lift, reversal and settle');
