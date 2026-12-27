// Batch a frame into a numeric display list. Opcode definitions are mirrored in InkFrame.
const rgb = s => parseInt(s.length === 4 ? s.slice(1).split('').map(c=>c+c).join('') : s.slice(1), 16);
function bake(name,fc,oc,dots) {
  const [w,h,id]=WORDS[name];
  return {width:w+56,height:h+56,id,ink:rgb(fc),edge:rgb(oc),dots:+dots};
}
class Path2D {
  constructor(){ this.commands=[]; }
  moveTo(x,y){this.commands.push(1,x,y)}
  lineTo(x,y){this.commands.push(2,x,y)}
  bezierCurveTo(...v){this.commands.push(3,...v)}
  closePath(){this.commands.push(4)}
  quadraticCurveTo(...v){this.commands.push(5,...v)}
  arc(x,y,r,a,b,ccw=false){this.commands.push(6,x,y,r,a,b,+ccw)}
  ellipse(x,y,rx,ry,angle,a,b,ccw=false){this.commands.push(7,x,y,rx,ry,angle,a,b,+ccw)}
  roundRect(x,y,w,h,r){this.commands.push(8,x,y,w,h,r)}
}
class Recorder extends Path2D {
  constructor(){
    super();this.out=[];this.stack=[];this.fillStyle=this.strokeStyle=P.ink;
    this.lineWidth=1;this.lineJoin='round';this.lineCap='round';
  }
  beginPath(){this.commands=[]}
  save(){this.stack.push([this.fillStyle,this.strokeStyle,this.lineWidth,this.lineJoin,this.font,this.lineCap]);this.out.push(9)}
  restore(){[this.fillStyle,this.strokeStyle,this.lineWidth,this.lineJoin,this.font,this.lineCap]=this.stack.pop();this.out.push(10)}
  translate(x,y){this.out.push(11,x,y)}
  scale(x,y){this.out.push(12,x,y)}
  rotate(a){this.out.push(13,a)}
  fill(p=this,rule){this.out.push(...p.commands,14,rgb(this.fillStyle),+(rule==='evenodd'))}
  stroke(p=this){
    const style=(this.lineJoin==='miter'?1:0) | (this.lineCap==='butt'?2:0);
    this.out.push(...p.commands,15,rgb(this.strokeStyle),this.lineWidth,style)
  }
  clip(p=this,rule){
    this.clipCommands=p.commands;
    this.rule=rule;
    this.out.push(...p.commands,16,+(rule==='evenodd'))
  }
  fillRect(x,y,w,h){
    // The core shades a clipped silhouette using a 20,000-point rectangle.
    // Emit just that silhouette, even when the last lobe shrinks away.
    if(w===20000 && h===20000 && this.clipCommands){
      this.fill({commands:this.clipCommands},this.rule);
      return;
    }
    this.out.push(17,rgb(this.fillStyle),x,y,w,h)
  }
  drawImage(c,x,y,w,h){this.out.push(18,c.id,c.ink,c.edge,c.dots,x,y,w,h)}
  fillText(t,x,y){this.text(t,x,y,this.fillStyle,0)}
  strokeText(t,x,y){this.text(t,x,y,this.strokeStyle,this.lineWidth)}
  text(t,x,y,c,lw){
    const units=String(t).split('').map(c=>c.charCodeAt(0));
    this.out.push(19,x,y,rgb(c),lw,parseFloat(this.font?.match(/[\d.]+px/)?.[0])||26,this.textAlign==="left"?0:this.textAlign==="right"?1:0.5,units.length,...units)
  }
}
let g,now=0, timers=[], particles=[];
const behind = {};
function later(ms,f){timers.push({at:now+ms/1000,f})}
function add(life,draw,layer){const p={life,draw,layer,t:0};particles.push(p);return p}
function frame(dt){
  if(painter || segment || stepper || fieldSpring || accordion || pull || agent || deck || tabs) dt=Math.min(dt,0.034);
  now+=dt;
  const due=timers.filter(q=>q.at<=now);
  timers=timers.filter(q=>q.at>now);
  for(const q of due) q.f();
  if(painter) painter.advance(dt);
  if(agent) agent.advance(dt);
  const front=new Recorder(), backLayer=new Recorder();
  if(segment) segment.draw(backLayer,dt);
  particles=particles.filter(p=>!p.dead && (p.t+=dt)<p.life);
  for(const p of particles){
    g=p.layer===behind?backLayer:front;
    g.save();p.draw(p.t/p.life,p.t,dt);g.restore();
  }
  const data=new Float64Array(1+backLayer.out.length+front.out.length);
  data[0]=backLayer.out.length;
  data.set(backLayer.out,1);data.set(front.out,1+data[0]);
  if(segment) data.segmentPhase=segment.phase;
  if(stepper) stepper.sample(data,dt);
  if(accordion) accordion.sample(data,dt);
  if(deck) deck.sample(data,dt);
  if(tabs) tabs.sample(data,dt);
  if(agent) {
    data.agentX=agent.scaleX;
    data.agentY=agent.scaleY;
    data.agentAngle=agent.angle;
  }
  if(pull) {
    data.stretch=Math.max(0,pull.step(dt));
    data.recoil=recoil.step(dt);
  }
  if(fieldSpring) {
    const scale=fieldSpring.step(dt);
    data.inputScale=Math.abs(scale-1)<.0006 ? 1 : scale;
  }
  if(painter){
    data.fraction=painter.p;
    data.tagScale=painter.tagScale;
    const quiet=painter.inline || (painter.p===0 && painter.ck.x<0.02 && painter.rest.x<0.02);
    data.settled=quiet && painter.p===painter.goal && painter.size.x<0.6 &&
      painter.spd<=0.02 && particles.length===1;
  }
  return data;
}
