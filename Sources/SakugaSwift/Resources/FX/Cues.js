// Local coordinates in points, relative to the SwiftUI control's center.
// Each sequence uses the reference component's beats and the shared geometry primitives.
let painter, pull, recoil;
let lastShu=-2,lastType=-2;
function cue(name,x=0,y=0,a=0,b=0,label="",off=[]) {
  const dir=a<0?-1:1;
  const both=f=>{f(-1);f(1)};
  const word=(id,size=110,life=.36,dx=0,dy=-68,extra={})=>
    sfx(id,x+dx,y+dy,{size,life,rot:-.09,...extra});
  const stars=(dx,dy)=>{kira(x+dx,y+dy,{r:16});later(55,()=>kira(x+dx+16,y+dy+10))};
  const cubes=(n=6)=>yutaponCubes(x,y,{n,size:13,speed:210,life:.78,spread:36});
  const air=(side=1)=>puff(x+side*42,y+16,{size:11,vx:side*48,vy:-25});
  switch(name) {
    case 'press':
      ticks(x,y-(b||52)/2-6,{dir:-Math.PI/2,n:3,r:4,len:14,fan:.5});
      both(d=>wob(x+d*((a||140)/2+6),y,{dir:d,r:10,life:.3}));
      lines(x,y+(b||52)/2+10,{n:3,dir:0,len:16,spread:.1,life:.25});break;
    case 'button': {
      const enabled=part=>!off.includes(part);
      if(enabled("burst")) burst(x,y,{r:98,spikes:17,life:.48,layer:behind});
      if(enabled("shards")) shards(x,y,{n:11,speed:260,size:9,life:.95,arc:6.28,grav:300});
      if(enabled("smoke")) for(const [i,j] of [[-1,-.5],[1,-1],[-1,.9],[1,1]])
        puff(x+i*(a/2+6),y+j*26,{size:rnd(12,16),n:5,vx:i*46,vy:j*30-6,life:rnd(.75,1.05)});
      if(enabled("lettering")) word('don',176,1.05,10,-84,{rot:-.12});
      if(enabled("accentMarks")) ticks(x-96,y-70,{dir:-2.4,n:2,r:4,len:22,life:.45});
      if(enabled("accentMarks")) ticks(x+110,y-60,{dir:-.7,n:2,r:4,len:22,life:.45});
      later(200,()=>{
        both(d=>{
          if(enabled("accentMarks")) wob(x+d*(a/2+8),y,{dir:d});
          if(enabled("shards")) shards(x+(d<0?-30:34),y+30,{n:2,speed:20,size:6,dir:Math.PI/2,arc:1,grav:380});
        });
        if(!enabled("smoke")) return;
        donut(x+6,y-44,{r:30,vx:22,vy:-52,life:1.25});
        later(90,()=>donut(x+54,y-50,{r:18,vx:34,vy:-40,life:1.1}));
        later(170,()=>donut(x+86,y-46,{r:10,vx:40,vy:-30,life:.95}));
      });break;
    }
    case 'corner':ticks(x,y,{dir:-1.05,n:3,r:5,len:17,fan:.36,life:.5});break;
    case 'done':stars(0,0);break;
    case 'check':
      slash(x+8,y+2,{len:150,ang:-.42,thick:13,life:.5});
      slash(x-6,y+12,{len:110,ang:2.72,thick:7,life:.55});
      lines(x-34,y+16,{len:34,n:4});shards(x,y,{n:6,speed:190,size:6,arc:6.28,grav:260});
      later(380,()=>kira(x+24,y-22));word('zuza',112,.95,30,-62,dotted());break;
    case 'puff':puff(x,y,{n:4,size:9,life:.5});break;
    case 'radio':
      ticks(x,y,{dir:-2.3,n:4,r:20,len:15,fan:.36,life:.5});
      lines(x-26,y+18,{n:3,dir:2.6,len:26,spread:6});
      puff(x+26,y-22,{size:8,n:3,vx:16,vy:-14,life:.7});
      later(120,()=>puff(x+78,y+2,{size:7,n:3,vx:10,vy:-10,life:.6}));
      word('pon',86,.8,70,-76,{...hollow(),rot:.06});break;
    case 'drag':{
      const big=Math.min(1,Math.abs(a)/2.4);
      puff(x-dir*rnd(14,30),y-rnd(2,12)-big*8,{size:rnd(6,9)+big*9,n:4,vx:-dir*rnd(26,70),vy:-rnd(22,58)*(.5+big),life:rnd(.7,1.15)});
      lines(x-dir*16,y+rnd(-4,12),{n:1,dir:dir>0?Math.PI:0,len:50+big*50,spread:2,life:.24});
      if(Math.random()<.3)shards(x-dir*20,y+6,{n:1,size:3.5,speed:120});
      if(Math.abs(a)>1.5&&now-lastShu>1.1){lastShu=now;word('shu',104,.75,-dir*6,-78,{col:P.line,edge:P.fill})}
      break;}
    case 'release':
      if(Math.abs(a)>1.3){
        slash(x+dir*34,y,{len:150,ang:dir>0?0:Math.PI,thick:12,life:.5,col:P.shade});
        burst(x+dir*4,y,{r:24,spikes:11,life:.28});shards(x,y,{n:4});ticks(x,y);
        later(520,()=>{puff(x-dir*60,y-34,{size:11,n:4,vy:-10});puff(x-dir*22,y-22,{size:6,n:3,vy:-8});wob(x-dir*82,y-34,{dir:-1,r:9})});
      }
      if(b)shards(x,y,{n:5,dir:dir>0?Math.PI:0,arc:2});break;
    case 'inputFocus':
    case 'input': {
      if(!fieldSpring) fieldSpring=new Spring(1,700,16);
      if(name==='inputFocus'){
        fieldSpring.x=1.04;
        ticks(x,y,{dir:-1.05,n:3,r:5,len:17,fan:.36,life:.5});
      } else {
        fieldSpring.x=.985;
        puff(x,y,{size:rnd(4,6),n:2,vy:-22,vx:rnd(-10,10),life:.4});
        if(Math.random()<.35) shards(x,y-4,{n:2,speed:110,size:3,life:.5});
      }
      break;
    }
    case 'type':ticks(x,y,{len:6,n:2});if(now-lastType>.32){word('katakata',80,.17,-14,-50);lastType=now}break;
    case 'send':
      ignitionFlare(x,y);later(135,()=>{beamJet(x,y,{height:146,width:34,life:.45});cubes(8);word('doon',132,.46,-22,-210)});
      later(610,()=>smokeRingWisp(x,y));break;
    case 'otp':
      both(air);ticks(x,y);if(a===1)word('ka',96,.19,-6,-62);
      if(a>1){animeBolt(x-60,y,x,y,{color:'pink'});cubes(3);if(a<4)word('bachi',112,.2,-26)}
      if(a===4){inkBurst(0,y,{r:144,layer:behind});animeBolt(-115,y,115,y);cubes(8);word('don',152,.29,-86,-78);later(360,()=>stars(17,-28))}break;
    case 'step': {
      // x is the signed cap center in canvas coordinates. y selects the compact layout.
      if(!stepper) stepper=new StepperMotion();
      stepper.kick(dir);
      const [from,to]=label ? label.split(',') : [String(b).padStart(2,'0'),String(b+a).padStart(2,'0')];
      const side=Math.sign(x)||dir;
      const cap=x||side*69;
      // Keep the crown below adjacent labels when the host has a 32 pt row.
      afterimageRoll(0,y ? -dir*26 : -12,from,to,{dir:-dir,dist:y ? 28 : 96,life:.48});
      stepWedges(cap,side);
      puff(cap+side*26,16,{size:7,n:3,vx:side*18,vy:8,life:.36});
      sfx('kacha',side*(y ? 90 : 82),-dir*(y ? 50 : 48),{size:96,rot:side*.14,life:.44});
      break;
    }
    case 'progress':
      if (!painter) {
        painter = new ProgressPainter(x, label === 'inline', clamp(b));
        add(Infinity, (_, t, dt) => painter.paint(t, dt));
      }
      painter.set(a);
      break;
    case 'rate':
      ticks(x,y,{n:5,r:20,len:15});word('pon',a===5?120:92,.85,20,-56,{...hollow(),rot:.08});
      if(a===5){burst(x,y,{r:72,layer:behind});shards(x,y)}later(300,()=>kira(x-22,y-30));break;
    case 'combo':
      zSlash(0,y,196,54);shards(x,y,{size:6});word('shakin',122,.2,-x+2);
      if(a===5)later(210,()=>{starNova(x,y);both(air);word('kiraan',132,.27,-x-4,-72);stars(8,-18)});break;
    case 'turbo':ticks(x,y,{col:P.accent});pebble(x,y);puff(x,y,{size:6,n:3});if(a>1.6)animeBolt(x,y,x+rnd(-72,72),y-50,{width:6,life:.2});break;
    case 'max':
      inkBurst(x,y,{r:168,doubleLayer:true,layer:behind});dialBackfire(x,y,74);cubes(8);
      both(d=>{animeBolt(x+d*42,y,x+d*155,y-105);animeBolt(x+d*52,y,x+d*140,y+96)});
      word('dododo',148,.36,2,-96);break;
    case 'charge':suctionLines(x,y);pebble(x+rnd(-92,92),y+35,{size:7});if(a===1)word('gigigi',112,.22,4,-62);break;
    case 'deploy':
      inkBurst(x,y,{doubleLayer:true,layer:behind});ring(x,y,{rx:154,ry:43,rot:-.18});
      both(d=>smokePlume(x,y,{ang:d>0?-.6:-2.54}));cubes(10);shards(x,y);word('zubaan',158,.28,2,-84);later(320,()=>stars(76,-28));break;
    case 'copy':both(d=>wob(x+d*126,y,{dir:d}));
      later(95,()=>{impactFlash(x,y,{r:134,layer:behind});word('kasha',138,.14,-18,-82)});
      later(240,()=>{cubes();shards(x,y)});later(580,()=>stars(95,-42));break;
    case 'agent':
      if(!agent) agent=new AgentMotion();
      agent.change(label,x||176,y||1);
      break;
    case 'accordion':
      accordion=new AccordionMotion(x||256,y||48,a||122,b,label==='inline');break;
    case 'clap':ring(x,y,{rx:96,ry:18});donut(x,y);ticks(x,y);word('pachin',112,.6,12,48);break;
    case 'tabs':
      if(!tabs) tabs=new RaisedTab(x,a);
      tabs.go(y,b,Number(label)||38);
      break;
    case 'segment':
      segment=new SegmentMotion(x,y,Math.max(28,a),Math.max(28,b),label==="inline");break;
    case 'select':seamSlash(x,y,196);shards(x,y);word('shupa',114,.135,38,54);
      later(140,()=>{both(air);lines(x,y+44);word('patapata',88,.34,112,72,hollow())});break;
    case 'unroll':both(air);word('pon',74,.11,98,-16);scrollUnfurl(x,y,196,a||128);later(125,()=>word('shururu',96,.24,0,a+36));break;
    case 'roll':scrollRollShut(x,y,196,a||128);later(150,()=>word('shu',96,.24,0,102));break;
    case 'tip':later(120,()=>{ring(x,y-26,{rx:22,ry:5});both(d=>puff(x+74*d,y-65,{size:8}));ticks(x+65,y-86);word('kachi',80,.64,45,-116,hollow())});break;
    case 'dialog':smearTrail(x,y,260,130,{vertical:true,layer:behind});word('hyun',104,.14,-102,-118);
      later(145,()=>{groundSlamSmoke(x,y+72);cubes(9);word('zudon',156,.38,0,-160)});break;
    case 'zip':dialogZipDismiss(x,y+68);word('shu',96,.36,86,-10);break;
    case 'command':focusLines(x,y,{rx:168,ry:95});word('bashi',118,.36,0,-128);break;
    case 'execute':slashWrap(x,y,248,34,{backLayer:behind});word('supa',98,.18);later(180,()=>{inkBurst(x,y,{layer:behind});word('don',132,.42)});break;
    case 'toast':lines(x-102,y,{n:10,len:110});both(air);shards(x-92,y);word('zuza',124,.8,-34,-58,dotted());wob(x+124,y);break;
    case 'incoming':
      itanoContrail(t=>{
        const m=1-t,rip=10*Math.sin(t*Math.PI*3)*Math.sin(t*Math.PI);
        return [x-168*m*m*m-612*m*m*t-354*m*t*t+rip*.4,y+70*m*m*m-132*m*m*t-42*m*t*t+rip];
      },{width:18,life:.5,flightFrac:.62,cardLabel:label,cardW:224,cardH:44,startScale:.78,alignEnd:true,bankScale:.42,trailLayer:behind});
      word('hyururu',96,.28,-96,-102);break;
    case 'dismiss':{
      const dx=a===0?124:a, dy=-92;
      itanoContrail(t=>[x+dx*t+Math.sin(t*TAU)*24*Math.sin(t*Math.PI),y+dy*t-Math.sin(t*Math.PI*1.5)*18*Math.sin(t*Math.PI)],
        {width:15,life:.46,flightFrac:.6,cardLabel:label,flames:true,cardW:224,cardH:44,endW:132,endH:32,alignStart:true,
         onArrive:()=>{smokePlume(x+dx,y+dy,{ang:-.78,startR:4,len:58,headR:22,life:.3});word('bon',88,.3,dx,dy-40)}});
      break;}
    case 'hover':both(d=>pebble(x+105*d,y+15));word('gogo');break;
    case 'drop':impactRays(x,y,{layer:behind});ring(x,y,{rx:135,ry:38});cubes(10);both(d=>smokePlume(x,y,{ang:d>0?-.7:-2.45}));word('dogon',142,.46);break;
    case 'swipe':
      if(label==='trail'){
        lines(x-dir*b*.45,0,{n:2,dir:dir>0?Math.PI:0,len:52,spread:42,life:.2});
      } else {
        deck=new DeckFlight(x,dir,b||210,y||158,label==='return',label==='inline');
      }
      break;
    case 'lift':both(air);windRibbon(x,y);word('fuwa',82,.17,8,-48,{col:P.shade});break;
    case 'lock':mechaExhaust(x,y,108);cubes(5);both(d=>ticks(x+105*d,y,{dir:d>0?0:Math.PI,col:P.accent}));word('gachan',138,.28,2,b-54);later(320,()=>stars(92,-16));break;
    case 'refresh': {
      if(label==='preview'){
        pull=new Spring(0,380,17);pull.to=78;
        recoil=new Spring(0,440,11);
        break;
      }
      // Keep velocity when releasing the web simulation's 340ms pull.
      if(!pull || pull.to!==78) pull=new Spring(a,380,17);
      pull.to=0;
      recoil=new Spring(0,440,11);
      if(label==='cancel') break;
      recoil.x=13;recoil.v=-160;
      const edge=b>0 ? b : 128;
      liquidBurst(x,y+8,{halfW:edge+2,topH:48,life:.52});
      word('basha',126,.46,4,-76,{rot:-.1});
      later(420,()=>{
        const qy=y+12+Math.max(0,pull.x);
        kira(x+edge-8,qy+4,{r:14,life:.78});
        ticks(x+edge+4,qy-6,{dir:-.7,n:2,r:4,len:10});
      });
      break;
    }
  }
}

// Native adaptation of segmented/segmented.js. Centers are relative to the
// bar, and the two cells may have different widths. The thumb is behind real
// SwiftUI labels. All effects and the thumb share one frame clock.
let segment;
class SegmentMotion {
  constructor(start,end,fromWidth,toWidth,inline) {
    const d=this.dir=end>=start?1:-1;
    this.inline=inline;
    this.from=start-fromWidth/2;
    this.to=end-toWidth/2;
    this.w0=fromWidth; this.w1=toWidth;
    this.phase=0; this.age=0;
    const spring=(x,to,k,c)=>{const s=new Spring(x,k,c);s.to=to;return s};
    this.x=spring(this.from,this.from+d*(inline?8:24),360,18);
    this.w=spring(fromWidth*(inline?1.1:1.58),fromWidth*(inline?1.15:1.65),360,18);
    this.y=spring(0,0,380,14);
    this.sx=spring(1.06,1,460,14);
    this.sy=spring(.78,.84,460,14);
    this.rot=spring(0,0,320,12);
    const heel=start-d*fromWidth*.48;
    for(const side of [-1,1])
      puff(heel,side*14,{size:inline?6:9,n:3,vx:-d*38,vy:side*14,life:.11});
    sfx('shun',start+d*20,inline?-30:-54,{size:inline?49:108,rot:-.10*d,life:.095});
    later(72,()=>{
      if(segment!==this)return;
      this.phase=1; this.age=0;
      this.x.x=this.x.to=this.to; this.w.x=this.w.to=toWidth;
      afterimageDash(start,end,0,{w:Math.max(fromWidth,toWidth),h:inline?18:36,r:18,steps:0,life:.105});
    });
    later(172,()=>{
      if(segment!==this)return;
      this.phase=2;
      this.rot.x=d*(inline?Math.min(18,1600/toWidth):48);
      this.y.x=inline?-4:-12;
      this.sx.x=.88; this.sx.to=1; this.sy.x=1.12; this.sy.to=1;
      brakeDust(end-d*toWidth*.42,7,{dir:d,scale:inline?.54:1.24,life:.22});
      yutaponCubes(end+d*(toWidth*.48+(inline?-9:12)),0,
        {n:3,speed:inline?72:155,size:inline?5:9.8,life:.22,grav:210,spread:inline?10:24,
         dir:d>0?-.25:Math.PI+.25,arc:1.25,focal:155});
      sfx('kyu',end+d*8,inline?-30:-60,{size:inline?49:106,rot:.08*d,life:.21});
    });
    later(375,()=>{
      if(segment!==this)return;
      kira(end+toWidth*.38,-16,{r:inline?9:16,life:.76});
      later(55,()=>{if(segment===this) kira(end+toWidth*(inline?.44:.54),inline?-23:-28,{r:inline?5:9.5,life:.62})});
    });
  }
  draw(g,dt) {
    const d=this.dir, x=this.x.step(dt), w=Math.max(28,this.w.step(dt));
    const y=this.y.step(dt), sx=this.sx.step(dt), sy=this.sy.step(dt), angle=this.rot.step(dt);
    const h=this.inline?30:29;
    this.age+=dt;
    if(this.phase===1){
      const k=clamp(this.age/.11), shrink=1-Math.max(0,(k-.72)/.28)**2;
      if(shrink<=.08)return;
      for(const [i,color] of ['#e3e0ff','#c5c0ff','#9892f7'].entries()){
        const gx=lerp(this.from,this.to,i/2);
        const gw=lerp(Math.max(this.w0,56),Math.max(this.w1,64),i/2)*(this.inline?1:1.18);
        g.beginPath();g.roundRect(gx,-h*shrink/2,gw,h*shrink,h*shrink/2);
        g.fillStyle=color;g.fill();
      }
      return;
    }
    if(this.age>1.4)return;
    const launch=this.phase===0;
    const originX=w*(launch?.5:d>0?.85:.15), originY=h*(launch?.85:.92);
    // At full width the launch must extend toward the destination in both directions.
    const left=this.inline && launch && d<0 ? x+this.w0-w : x;
    g.save();g.translate(left+originX,-h/2+y+originY);g.rotate(angle*Math.PI/180);
    g.scale(sx,sy);g.translate(-originX,-originY);
    g.fillStyle=P.ink;g.beginPath();
    if(launch){
      if(d<0){g.translate(w,0);g.scale(-1,1)}
      g.scale(1,h/32);
      const nose=Math.min(w*.44,38);
      g.moveTo(16,1);g.lineTo(w-nose,1);
      g.quadraticCurveTo(w-nose*.28,2,w,16);g.quadraticCurveTo(w-nose*.28,30,w-nose,31);
      g.lineTo(16,31);g.arc(16,16,15,Math.PI/2,Math.PI*1.5);g.closePath();
    }else g.roundRect(0,0,w,h,h/2);
    g.fill();g.restore();
  }
}

// Sakuga VFX stepper.js (MIT, see Original/LICENSE). Each press resets displacement,
// retaining the velocity of an interrupted step and the lifetime of older particles.
let stepper, fieldSpring;
class StepperMotion {
  scale=new Spring(1,480,16);
  tilt=new Spring(0,300,12);
  digit=new Spring(0,520,18);
  kick(dir) {
    this.scale.x=.84;
    this.tilt.x=dir*3.8;
    this.digit.x=dir*14;
    this.start=now;
    this.dir=dir;
  }
  sample(data,dt) {
    const s=this.scale.step(dt), r=this.tilt.step(dt), y=this.digit.step(dt);
    const still=Math.abs(s-1)<.001 && Math.abs(this.scale.v)<.01 && Math.abs(r)<.02;
    data.stepScale=still ? 1 : s;
    data.stepTilt=still ? 0 : r;
    data.stepDigit=Math.abs(y)<.2 && Math.abs(this.digit.v)<1 ? 0 : y;
    const age=now-this.start;
    data.stepHit=this.dir*clamp(Math.min(age/.12,(.28-age)/.12));
  }
}
function stepWedges(cap,delta) {
    add(0.32, (k, t) => {
      const s = back(clamp(t / 0.06)) * (1 - inn(clamp((k - 0.48) / 0.52)));
      if (s < 0.08) return;

      const specs = delta > 0
        ? [[-1.02, 16, 42, 11], [-0.42, 16, 28, 8.5], [0.95, 16, 32, 9.5]]
        : [[-2.12, 16, 42, 11], [-2.72, 16, 28, 8.5], [2.19, 16, 32, 9.5]];
      for (const [ang, r0, len, w] of specs) {
        const ca = Math.cos(ang), sa = Math.sin(ang), nx = -sa, ny = ca;
        const x0 = cap + ca * r0, y0 = sa * r0;
        const x1 = x0 + ca * len * s, y1 = y0 + sa * len * s;
        g.beginPath();
        g.moveTo(x0, y0); g.lineTo(x1 + nx * w * 0.5 * s, y1 + ny * w * 0.5 * s); g.lineTo(x1 - nx * w * 0.5 * s, y1 - ny * w * 0.5 * s);
        g.closePath(); g.fillStyle = P.accent; g.fill();
      }
    });
}

// Adapted from Sakuga VFX accordion.js (MIT, see Original/LICENSE).
// A fresh scene per transition cancels every delayed beat on reversal.
let accordion;
class AccordionMotion {
  constructor(width,header,body,startHeight,inline) {
    const sc=inline ? .48 : 1, edge=width/(2*sc), top=-header/(2*sc), bottom=-top+body/sc;
    const opening=startHeight<0;
    this.start=now;
    this.height=new Spring(opening?Math.min(body,16):startHeight,340,15);
    this.cape=new Spring(0,260,11);
    this.crack=new Spring(opening?1:0,420,14);
    this.pitch=new Spring(0,300,14);
    this.arrow=new Spring(opening?-90:180,420,16);
    if(!opening) {
      this.arrow.to=0;
      this.height.to=0;
      this.cape.x=-.35;
      donut(0,38,{r:24,vx:0,vy:-12,life:.78});
      ticks(edge+(inline?-30:4),20,{dir:0,n:3,r:6,len:12,fan:.45,life:.34});
      sfx('pachin',6,46,{size:96,rot:-.06,life:.65});
      return;
    }
    for(const dir of [-1,1]) windSpear(dir*16,-top+8,{dir,len:146,thick:9,life:.10});
    shards(0,-top+18,{n:2,speed:95,size:5,dir:Math.PI/2,arc:.8,grav:240,life:.10});
    sfx('shu',-10,inline?-31:-54,{size:96,rot:-.14,life:.095});
    later(105,()=>{
      this.crack.to=0;
      this.arrow.to=180;
      this.height.x=body*.94;
      this.height.to=body;
      this.height.v=340;
      this.cape.x=1.45;
      this.pitch.x=-20;
      for(const dir of [-1,1]) {
        capeVortex(dir*(edge-(inline?93:54)),bottom-(inline?61:8),{dir,scale:1.05,life:.21});
      }
      this.wedges(edge-(inline?27:0),top,bottom-(inline?38:0));
      sfx('basa',6,inline?-24:-62,{size:148,rot:-.06,life:.24});
    });
    later(255,()=>{
      this.cape.x=0;
      const x=inline ? edge-17 : edge+16;
      puff(x,-top+28,{size:9,n:3,vx:22,vy:-8,life:.2});
      puff(x+8,bottom-26,{size:10.5,n:3,vx:28,vy:4,life:.21});
      puff(x-12,bottom+(inline?-14:14),{size:7.5,n:2,vx:16,vy:12,life:.2});
    });
    for(let i=0;i<3;i++) later(255+i*32,()=>{
      const y=-top+(i+.5)*body/(3*sc);
      lines(10-edge,y,{n:4,dir:Math.PI,len:70,spread:7,life:.16});
      lines(edge-10,y,{n:3,dir:0,len:56,spread:7,life:.16});
    });
    later(470,()=>{
      kira(-edge-10,top+8,{r:13,life:.78});
      kira(edge+8,top+18,{r:10,life:.72});
      kira(edge+10,bottom-4,{r:16,life:.88});
    });
    later(530,()=>kira(edge-8,bottom+14,{r:8.5,life:.64}));
  }
  wedges(edge,top,bottom) {
    add(.19,(k,t)=>{
      const s=back(clamp(t/.06))*(1-inn(clamp((k-.5)/.5)));
      if(s<.08) return;
      for(const [x,y,a,l,w] of [
        [6-edge,top+20,-2.28,54,15],[2-edge,top+42,-2.62,36,10],
        [edge-6,top+20,-.86,54,15],[edge-2,top+42,-.52,36,10],
        [-34,bottom+12,2.05,36,11],[34,bottom+12,1.09,36,11]
      ]) {
        const dx=Math.cos(a),dy=Math.sin(a),X=x+dx*l*s,Y=y+dy*l*s,r=w*s*.5;
        g.beginPath();g.moveTo(x,y);
        g.lineTo(X-dy*r,Y+dx*r);g.lineTo(X+dy*r,Y-dx*r);
        g.closePath();g.fillStyle=P.accent;g.fill();
      }
    });
  }
  sample(data,dt) {
    data.foldAge=now-this.start;
    data.foldHeight=Math.max(0,this.height.step(dt));
    data.foldBow=this.cape.step(dt);
    data.foldCrack=this.crack.step(dt);
    data.foldPitch=this.pitch.step(dt);
    data.foldAngle=this.arrow.step(dt);
  }
}

// Adapted from agent-status/agent-status.js, Justin Finkelman (MIT, Original/LICENSE).
// The center is local to this pill. The two layers straddle the transformed face.
let agent;
class AgentMotion {
  constructor() {
    this.sy = new Spring(1, 440, 15);
    this.pop = new Spring(1, 320, 13);
    this.tilt = new Spring(0, 260, 12);
    this.back = behind;
  }
  change(st, width, scale) {
    this._state = st;
    this.acc = 0;
    // The inline text stays full-size while artwork shrinks. Anchor side
    // effects to the measured rim so trails clear the longer app label.
    this.shift = scale < 1 ? Math.max(0,width / (2 * scale) - 88) : 0;
    const edge = this.shift;
    const c = {x:0, y:0, w:width / scale};

    if (st === 'idle') {
      this.tilt.to = 0; this.sy.to = 1;
    } else if (st === 'thinking') {
      this.tilt.to = 0; this.sy.x = 0.88; this.sy.to = 1;
      // 3D rocks & dust layered BOTH behind (this.back) AND in front (null) of the pill so it sits INSIDE the swirling aura!
      const backRocks = [
        [c.x - 56, c.y - 16, rnd(8.2, 10.0), -rnd(26, 36)], // peeks out from behind top-left border!
        [c.x + 50, c.y + 24, rnd(7.8, 9.4),  -rnd(16, 24)], // peeks out from behind bottom-right border!
        [c.x - 6,  c.y + 30, rnd(7.0, 8.6),  -rnd(22, 32)], // rises straight up behind the pill!
      ];
      for (const [px, py, sz, vy] of backRocks) pebble(px, py, { size: sz, vy, life: rnd(0.58, 0.72), drift: 6, layer: this.back });
      const frontRocks = [
        [c.x + 42, c.y - 23, rnd(8.6, 10.4), -rnd(14, 22), 5],  // overlaps IN FRONT of top-right pill border!
        [c.x - 42, c.y + 25, rnd(8.0, 9.6),  -rnd(2, 6),  10],  // overlaps IN FRONT of bottom-left pill border!
        [c.x - 16, c.y - 42, rnd(5.6, 7.0),  -rnd(18, 28), 6],  // floating high in front above pill
        [c.x - 98, c.y + 4,  rnd(6.4, 8.0),  -rnd(20, 32), 5],  // left flank
        [c.x + 102, c.y + 8, rnd(6.6, 8.2),  -rnd(20, 32), 5],  // right flank
      ];
      for (const [px, py, sz, vy, drift] of frontRocks) pebble(px, py, { size: sz, vy, life: rnd(0.54, 0.64), drift });

      // Iconic swirling curved ground power-up aura ring sweeping under the pill (matching concept-d Frame 2!)
      auraSwirl(c.x, c.y + 12, c.w * 0.54, { life: 0.72, layer: this.back });
      // Subtle foreground swirling curl hugging bottom-left & bottom-right rims (keeps text 100% readable!)
      puff(c.x - 66, c.y + 26, { size: 8.5, n: 3, vx: -18, vy: -2, life: 0.56 });
      puff(c.x + 66, c.y + 26, { size: 8.5, n: 3, vx:  18, vy: -2, life: 0.56 });

      // Crisp vertical rising lavender aura streaks behind & above the pill
      lines(c.x, c.y + 6,  { n: 7, dir: -Math.PI / 2, len: 64, spread: 88, life: 0.52, col: P.shade, layer: this.back });
      lines(c.x, c.y - 44, { n: 5, dir: -Math.PI / 2, len: 34, spread: 78, life: 0.46, col: P.shade });
      sfx('gogo', c.x + 6, c.y - 84, { size: 118, rot: -0.06, life: 0.64 });
    } else if (st === 'tool') {
      this.tilt.to = 0; this.tilt.x = -5; this.sy.x = 0.78; this.sy.to = 1; this.pop.x = 1.14; this.pop.to = 1;
      // Razor-sharp polygonal white+lavender anime lightning bolts shooting cleanly UP-RIGHT & DOWN-LEFT (matching concept-d Frame 3!)
      animeBolt(c.x + edge + 12, c.y - 26, c.x + edge + 88, c.y - 108, { width: 15, color: 'lav', life: 0.44 });
      animeBolt(c.x - edge - 10, c.y + 26, c.x - edge - 78, c.y + 94,  { width: 14, color: 'lav', life: 0.42 });
      // Bold hot-pink diagonal impact wedges flanking the bolt roots
      add(0.36, (k, t) => {
        const s = back(clamp(t / 0.06)) * (1 - inn(clamp((k - 0.5) / 0.5)));
        if (s < 0.08) return;
        for (const [ox, oy, ang, len, w] of [
          [-26, -32, -2.22, 34, 9.5], [-46, -24, -2.65, 22, 6.5],
          [ 68, -20, -0.52, 26, 7.5], [ 76, -10, -0.22, 18, 5.5],
          [ 30,  32,  0.92, 34, 9.5], [-60,  20,  2.65, 24, 6.8],
        ]) {
          const ca = Math.cos(ang), sa = Math.sin(ang), nx = -sa, ny = ca;
          const x0 = c.x + ox, y0 = c.y + oy, x1 = x0 + ca * len * s, y1 = y0 + sa * len * s;
          g.beginPath();
          g.moveTo(x0, y0); g.lineTo(x1 + nx * w * 0.5 * s, y1 + ny * w * 0.5 * s); g.lineTo(x1 - nx * w * 0.5 * s, y1 - ny * w * 0.5 * s);
          g.closePath(); g.fillStyle = P.accent; g.fill();
        }
      });
      sfx('bachi', c.x - 38, c.y - 68, { size: 116, rot: -0.14, life: 0.56 });
    } else if (st === 'streaming') {
      this.tilt.to = -9.5; this.sy.x = 0.9; this.sy.to = 1; this.pop.x = 1.08; this.pop.to = 1;
      lines(c.x - edge - 108, c.y + 4, { n: 8, dir: -0.17, len: 64, spread: 26, life: 0.36 });
      lines(c.x - 8, c.y - 34, { n: 3, dir: -0.17, len: 74, spread: 8, life: 0.36 });
      lines(c.x - 8, c.y + 34, { n: 3, dir: -0.17, len: 74, spread: 8, life: 0.36 });
      shards(c.x - edge - 96, c.y + 22, { n: 3, speed: 125, size: 5.5, dir: Math.PI - 0.18, arc: 0.62, grav: 36, life: 0.44 });
      // Crisp triple hot-pink streaming chevron arrows (>>>) neatly aligned above-right & below-right (matching concept-d Frame 4!)
      add(0.46, (k, t) => {
        const s = back(clamp(t / 0.08)) * (1 - inn(clamp((k - 0.55) / 0.45)));
        if (s < 0.08) return;
        g.save(); g.strokeStyle = P.accent; g.lineWidth = 3.2 * s; g.lineCap = 'round'; g.lineJoin = 'round';
        for (const [bx, by] of [[c.x + edge + 56, c.y - 42], [c.x + edge + 56, c.y + 32]]) {
          for (let q = 0; q < 3; q++) {
            const cx = bx + q * 16 + k * 14, cy = by - q * 2.5 - k * 2.4;
            g.beginPath(); g.moveTo(cx - 4 * s, cy - 5 * s); g.lineTo(cx + 3 * s, cy); g.lineTo(cx - 4 * s, cy + 5 * s); g.stroke();
          }
        }
        g.restore();
      });
      sfx('shubaba', c.x - 4, c.y - 72, { size: 122, rot: -0.15, life: 0.58 });
    } else if (st === 'done') {
      this.tilt.to = 0; this.sy.x = 0.78; this.sy.to = 1; this.pop.x = 1.14; this.pop.to = 1;
      puff(c.x - edge - 58, c.y + 38, { size: 10.5, n: 4, vx: -12, vy: 6, life: 0.76, layer: this.back });
      later(60, () => puff(c.x - edge - 82, c.y + 52, { size: 6.2, n: 3, vx: -10, vy: 8, life: 0.64, layer: this.back }));
      // Hero bold 4-point hot-pink sparkle with crisp outline right on the upper-right rim (matching concept-d Frame 5!)
      kira(c.x + edge + 82, c.y - 20, { r: 28, life: 0.98 });
      later(55, () => kira(c.x + edge + 48, c.y - 36, { r: 11, life: 0.74 }));
      sfx('kira', c.x - 6, c.y - 68, { size: 122, rot: -0.1, life: 0.88, ...hollow() });
    }
  }
  advance(dt) {
    const y = this.sy.step(dt), p = this.pop.step(dt), r = this.tilt.step(dt);
    const still = Math.abs(y - 1) < 0.001 && Math.abs(this.sy.v) < 0.01 && Math.abs(p - 1) < 0.001 && Math.abs(r) < 0.02;
    this.scaleX = still ? 1 : (1 + (1 - y) * 0.24) * p;
    this.scaleY = still ? 1 : y * p;
    this.angle = still ? 0 : r;
    const c = {x:0, y:0};
    const edge = this.shift;
    if (this._state === 'thinking') {
      this.acc += dt * 4.0;
      if (this.acc >= 1) {
        this.acc -= 1;
        const zone = Math.random();
        if (zone < 0.34) pebble(c.x + rnd(-72-edge, 72+edge), c.y - 24, { size: rnd(6.8, 9.6), vy: -rnd(16, 26), life: 0.58, drift: 7 });
        else if (zone < 0.62) pebble(c.x + rnd(-66-edge, 66+edge), c.y + 25, { size: rnd(6.4, 8.8), vy: -rnd(2, 6), life: 0.54, drift: 10 });
        else pebble(c.x + rnd(-72-edge, 72+edge), c.y + 32, { size: rnd(6.6, 9.2), vy: -rnd(28, 44), life: 0.64, drift: 6, layer: this.back });
        if (Math.random() < 0.55) {
          const frontDust = Math.random() < 0.5;
          const side = Math.random() < 0.5 ? -1 : 1;
          if (frontDust) puff(c.x + side * (edge + rnd(44, 72)), c.y + rnd(22, 28), { size: rnd(6.5, 9.2), n: 3, vx: side * rnd(16, 26), vy: -2, life: 0.54 });
          else puff(c.x + rnd(-70, 70), c.y + rnd(18, 28), { size: rnd(9, 13), n: 4, vx: rnd(-22, 22), vy: -6, life: 0.66, layer: this.back });
        }
      }
    } else if (this._state === 'streaming') {
      this.acc += dt * 6.5;
      if (this.acc >= 1) {
        this.acc -= 1;
        lines(c.x - edge - 104, c.y + rnd(-16, 20), { n: 2, dir: -0.17, len: rnd(42, 62), spread: 14, life: 0.28 });
        if (Math.random() < 0.4) shards(c.x - edge - 58, c.y + 24, { n: 1, speed: 95, size: 4.5, dir: Math.PI - 0.2, arc: 0.5, grav: 30, life: 0.42 });
      }
    }
  }
}

// Local port of swipe-deck/swipe-deck.js (Justin Finkelman, MIT, Original/LICENSE).
let deck;
class DeckFlight {
  constructor(start,dir,width,height,returning,inline) {
    this.x = new Spring(0,340,18);
    this.sc = new Spring(1,380,15);
    this.start=start;
    this.dir=dir;
    this.t=returning ? .24 : 0;
    if(returning){this.x.x=start;return}
    const c={x:start,y:0,w:width,h:height};
    dryBrushFangs(c.x - dir * (c.w * 0.32), c.y, c.h * 0.92, { dir, len: 148, life: 0.24 });
    windRibbon(c.x + dir * (c.w * 0.34), c.y + 34, { len: 138, ang: dir > 0 ? -0.18 : Math.PI + 0.18, curl: dir, thick: 11, life: 0.34 });
    windRibbon(c.x - dir * (c.w * 0.56), c.y - 34, { len: 86, ang: dir > 0 ? 0.14 : Math.PI - 0.14, curl: -dir, thick: 8.5, life: 0.30, layer: behind });
    ticks(c.x + dir * (c.w * 0.62), c.y - c.h * 0.44, { dir: dir > 0 ? -0.55 : -2.6, n: 3, r: 6, len: 14, life: 0.30 });
    ticks(c.x + dir * (c.w * 0.62), c.y + c.h * 0.44, { dir: dir > 0 ? 0.55 : 2.6, n: 2, r: 6, len: 12, life: 0.28 });
    sfx('hyun', c.x + dir * 20, c.y - c.h / 2 - (inline ? 9 : 46), { size: inline ? 74 : 128, rot: dir > 0 ? -0.14 : 0.14, life: 0.38 });

    // Advance card cleanly and spring next card up with bounce overshoot
    this.x.x = -dir * 22; this.x.v = dir * 190; this.x.to = 0;
    this.sc.x = 0.88; this.sc.v = 3.2; this.sc.to = 1;
    later(95, () => {
      if(deck !== this) return;
      const nc = {x:this.x.x,y:0,w:width*this.sc.x,h:height*this.sc.x};
      wob(nc.x - nc.w / 2 - 10, nc.y, { dir: -1, r: 14, life: 0.35 });
      wob(nc.x + nc.w / 2 + 10, nc.y, { dir: 1, r: 14, life: 0.35 });
      puff(nc.x - dir * (nc.w * 0.42), nc.y + nc.h * 0.42, { size: 8, n: 3, vx: -dir * 18, vy: 8, life: 0.55 });
    });
  }
  sample(data,dt) {
    const x=this.x.step(dt), scale=this.sc.step(dt);
    const stretch=1+Math.min(.24,Math.abs(this.x.v)*.0004);
    const still=Math.abs(x)<.2 && Math.abs(this.x.v)<1 && Math.abs(scale-1)<.002;
    data.deckX=still ? 0 : x;
    data.deckSX=still ? 1 : scale*stretch;
    data.deckSY=still ? 1 : scale/Math.sqrt(stretch);
    this.t+=dt;
    data.deckFly=this.t>=.24 ? 0 : this.dir;
    data.deckP=out(clamp(this.t/.24));
    data.deckShrink=1-inn(clamp((this.t/.24-.38)/.62));
    data.deckStart=this.start;
  }
}

// tabs/tabs.js (Justin Finkelman, MIT, Original/LICENSE). Measured edges
// relative to the strip center. Keep velocity when a new tap interrupts a slide.
let tabs;
class RaisedTab {
  constructor(left,width) {
    this.sx=new Spring(left,320,23);
    this.sw=new Spring(width,320,26);
    this.up=new Spring(0,420,13);
  }
  go(left,width,height) {
    this.dir=Math.sign(left-this.sx.to)||1;
    this.sx.to=left; this.sw.to=width; this.up.x=-5;
    this.height=height; this.pending=true;
  }
  sample(data,dt) {
    const x=this.sx.step(dt), w=this.sw.step(dt), u=this.up.step(dt);
    const extra=Math.min(46,Math.abs(this.sx.v)*.06);
    data.tabLeft=x-(this.sx.v<0?0:extra);
    data.tabWidth=Math.max(1,w+extra);
    data.tabLift=u;
    if(!this.pending || Math.abs(x-this.sx.to)>=3) return;
    this.pending=false; this.up.x=-7;
    const dir=this.dir, half=this.sw.to/2, cx=this.sx.to+half, cy=-5;
    ticks(cx,cy-this.height/2-12,{dir:-Math.PI/2,n:3,r:4,len:15,fan:.5,life:.5});
    puff(cx-dir*(half+12),cy-6,{size:9,n:4,vx:-dir*20,vy:-12,life:.7});
    later(90,()=>puff(cx-dir*(half+20),cy+14,{size:6,n:3,vx:-dir*14,life:.55}));
    lines(cx-dir*half,cy,{n:4,dir:dir>0?Math.PI:0,len:34,spread:10});
  }
}
