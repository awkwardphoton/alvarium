import {tokens} from './tokens.js';
import {outlines} from './shapes.js';
import {spring,springAt,motionProfile} from './spring.js';
export {tokens,outlines,spring,springAt,motionProfile};
const savedPalettes=new WeakMap(),initializedRoots=new WeakMap();let tooltipSequence=0;
const currentMode=target=>target.dataset.sxTheme??(matchMedia('(prefers-color-scheme:dark)').matches?'dark':'light');
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
const numeric=(v,fallback)=>Number.isFinite(Number(v)) && v!==null ? Number(v) : fallback;
const make=(tag,cls)=>{const node=document.createElement(tag);if(cls)node.className=cls;return node;};
const svgNode=(tag,attrs={})=>{const n=document.createElementNS('http://www.w3.org/2000/svg',tag);for(const [k,v] of Object.entries(attrs))n.setAttribute(k,v);return n;};
const attrNumber=(el,name,fallback)=>numeric(el.getAttribute(name),fallback);
/** Apply a complete Alvarium/Material exported palette; values are validated before writing. */
export function applyPalette(palette,{target=document.documentElement,mode=currentMode(target)}={}){
  const schemes=palette.schemes??palette,scheme=schemes[mode];if(!scheme)throw new TypeError('Palette must contain the selected light/dark scheme.');
  for(const role of Object.keys(tokens.colors.light))if(!/^#[\da-f]{6}$/i.test(scheme[role]??''))throw new TypeError(`Missing or invalid color: ${role}`);
  for(const role of Object.keys(tokens.colors.light))target.style.setProperty(`--sx-${role.replaceAll('_','-')}`,scheme[role]);
  savedPalettes.set(target,palette);return scheme;
}
export function setTheme(mode,{target=document.documentElement,palette}={}){
  if(!['auto','light','dark'].includes(mode))throw new TypeError('Theme must be auto, light or dark.');
  if(mode==='auto')delete target.dataset.sxTheme;else target.dataset.sxTheme=mode;
  palette??=savedPalettes.get(target);if(palette)applyPalette(palette,{target,mode:mode==='auto'?(matchMedia('(prefers-color-scheme:dark)').matches?'dark':'light'):mode});
  target.dispatchEvent(new CustomEvent('sx-theme-change',{bubbles:true,detail:{mode}}));
}
function loop(element,paint){
  let frame,elapsed=0,last,visible=true,closed=false;
  const reduced=matchMedia('(prefers-reduced-motion:reduce)');
  const stop=()=>{cancelAnimationFrame(frame);frame=null;last=null;};
  const tick=now=>{if(closed)return;elapsed+=last===null||last===undefined?0:Math.min(40,now-last);last=now;paint(elapsed);frame=requestAnimationFrame(tick);};
  const refresh=()=>{stop();paint(elapsed);if(!document.hidden && !reduced.matches && visible && !element.hasAttribute('paused'))frame=requestAnimationFrame(tick);};
  const observer=new IntersectionObserver(entries=>{visible=entries[0].isIntersecting;refresh();});observer.observe(element);
  document.addEventListener('visibilitychange',refresh);reduced.addEventListener('change',refresh);refresh();
  return()=>{closed=true;stop();observer.disconnect();document.removeEventListener('visibilitychange',refresh);reduced.removeEventListener('change',refresh);};
}
const ElementBase=globalThis.HTMLElement??class{};
export class AlvariumSlider extends ElementBase {
  static observedAttributes=['min','max','value','value-end','step','steps','variant','size','disabled','label','icon','stopper','name','aria-label'];
  connectedCallback(){if(this._connected)return;this._connected=true;this.classList.add('sx-slider');this._abort=new AbortController();this._inputs=[];this._handles=[];this._outputs=[];this._position=0;this._end=1;this._build();this._resize=new ResizeObserver(()=>this._paint());this._resize.observe(this);this._configure();
    const on=(type,fn)=>this.addEventListener(type,fn,{signal:this._abort.signal});
    on('pointerdown',e=>{if(e.target instanceof HTMLInputElement){this.setAttribute('data-pressed','');this._dragging=true;this._handleSpring?.();this._handleSpring=spring(v=>this.style.setProperty('--sx-handle-width',`${v}px`),{from:parseFloat(getComputedStyle(this).getPropertyValue('--sx-handle-width'))||4,to:2,...motionProfile(this).fastSpatial});}});
    const release=()=>{this._dragging=false;this.removeAttribute('data-pressed');this._handleSpring?.();this._handleSpring=spring(v=>this.style.setProperty('--sx-handle-width',`${v}px`),{from:parseFloat(getComputedStyle(this).getPropertyValue('--sx-handle-width'))||2,to:4,...motionProfile(this).fastSpatial});};
    document.addEventListener('pointerup',release,{signal:this._abort.signal});document.addEventListener('pointercancel',release,{signal:this._abort.signal});
    this.closest('form')?.addEventListener('reset',()=>setTimeout(()=>{this._readInputs();this._paint();},0),{signal:this._abort.signal});
  }
  disconnectedCallback(){this._abort?.abort();this._resize?.disconnect();this._handleSpring?.();this._valueSpring?.();this._connected=false;}
  attributeChangedCallback(name){if(this._connected&&!this._reflecting){if(name==='variant')this._build();this._configure(name==='value'||name==='value-end');}}
  _build(){this.replaceChildren();this._inputs=[];this._handles=[];this._outputs=[];this._semanticInputs=[];this._segments=[];this._marks=make('span');this._marks.setAttribute('aria-hidden','true');
    for(let i=0;i<4;i++){const s=make('span','sx-slider__segment');s.setAttribute('aria-hidden','true');this.append(s);this._segments.push(s);}
    for(let i=0;i<(this.getAttribute('variant')==='range'?2:1);i++){
      const input=make('input','sx-slider__input');input.type='range';input.addEventListener('input',e=>{e.stopPropagation();this._readInputs(i);this._paint();this.dispatchEvent(new Event('input',{bubbles:true}));});input.addEventListener('change',e=>{e.stopPropagation();this.dispatchEvent(new Event('change',{bubbles:true}));});
      input.addEventListener('focus',()=>input.style.zIndex='4');input.addEventListener('blur',()=>input.style.zIndex='2');
      const handle=make('span','sx-slider__handle'),output=make('output','sx-slider__label');handle.setAttribute('aria-hidden','true');output.setAttribute('aria-hidden','true');this.append(input,handle,output);this._inputs.push(input);this._handles.push(handle);this._outputs.push(output);const semantic=make('input');semantic.type='hidden';this.append(semantic);this._semanticInputs.push(semantic);
    }
    this._icon=make('span','sx-slider__icon sx-icon');this._icon.setAttribute('aria-hidden','true');this.append(this._marks,this._icon);
  }
  _configure(animate=false){
    this.dataset.size=['xs','s','m','l','xl'].includes(this.getAttribute('size'))?this.getAttribute('size'):'m';
    try{this._steps=JSON.parse(this.getAttribute('steps')??'[]');if(!Array.isArray(this._steps)||!this._steps.every((x,i,a)=>typeof x==='number'&&Number.isFinite(x)&&(i===0||x>a[i-1])))this._steps=[];}catch{this._steps=[];}
    this._min=this._steps.length?this._steps[0]:attrNumber(this,'min',this.getAttribute('variant')==='centered'?-100:0);this._max=this._steps.length?this._steps.at(-1):Math.max(this._min+.001,attrNumber(this,'max',100));
    const values=[attrNumber(this,'value',this.getAttribute('variant')==='centered'?0:this._min),attrNumber(this,'value-end',this._max)];
    this._inputs.forEach((input,i)=>{input.min=this._steps.length?0:this._min;input.max=this._steps.length?Math.max(0,this._steps.length-1):this._max;input.step=this._steps.length?1:(this.getAttribute('step')??'1');input.disabled=this.hasAttribute('disabled');input.name=this.getAttribute('name')?(this._inputs.length>1?this.getAttribute('name')+(i?'End':'Start'):this.getAttribute('name')):'';this._semanticInputs[i].name=this._steps.length?input.name:'';if(this._steps.length)input.name='';this._semanticInputs[i].disabled=input.disabled;input.setAttribute('aria-label',(this.getAttribute('aria-label')??'Slider')+(this._inputs.length>1?(i?' upper value':' lower value'):''));input.value=this._steps.length?this._nearest(values[i]):clamp(values[i],this._min,this._max);if(!input.dataset.initialized){input.defaultValue=input.value;input.dataset.initialized='true';}});
    this._readInputs();this._icon.textContent=this.getAttribute('icon')??'';this._icon.hidden=!this.getAttribute('icon');
    const next=this._position;if(animate&&!this._dragging){const from=this._paintedPosition??next;this._valueSpring?.();this._valueSpring=spring(p=>{this._paintedPosition=p;this._paint();},{from,to:next,...motionProfile(this).defaultSpatial});}else{this._paintedPosition=next;this._paint();}
  }
  _nearest(value){let n=0;this._steps.forEach((x,i)=>{if(Math.abs(x-value)<Math.abs(this._steps[n]-value))n=i;});return n;}
  _readInputs(changed){
    if(this._inputs.length>1 && +this._inputs[0].value>+this._inputs[1].value)this._inputs[changed??0].value=this._inputs[changed===1?0:1].value;
    const fraction=input=>this._steps.length>1?+input.value/(this._steps.length-1):this._steps.length===1?0:(+input.value-this._min)/(this._max-this._min);
    this._position=clamp(fraction(this._inputs[0]),0,1);this._end=this._inputs.length>1?clamp(fraction(this._inputs[1]),0,1):1;this._paintedPosition=this._position;
    this._inputs.forEach((input,i)=>{if(this._steps.length)input.setAttribute('aria-valuetext',String(this._steps[+input.value]));this._semanticInputs[i].value=this._steps.length?this._steps[+input.value]:input.value;});
  }
  _paint(){if(!this._inputs.length)return;const width=this.clientWidth,stopper=this.getAttribute('stopper')??'none',start=this._steps.length||['both','start'].includes(stopper)?6:2,end=this._steps.length||['both','end'].includes(stopper)?6:2;
    const x=p=>start+clamp(p,0,1)*Math.max(0,width-start-end),p=this._paintedPosition??this._position,a=x(p),b=x(this._end),variant=this.getAttribute('variant'),gap=8;
    let activeStart=0,activeEnd=a-gap,segments=[];
    if(variant==='range'){activeStart=a+gap;activeEnd=b-gap;segments=[[0,a-gap,false],[activeStart,activeEnd,true],[b+gap,width,false]];}
    else if(variant==='centered'){const zero=x(clamp(-this._min/(this._max-this._min),0,1));activeStart=Math.min(zero,a)+(a<zero?gap:3);activeEnd=Math.max(zero,a)-(a<zero?3:gap);segments=[[0,Math.min(a-gap,zero-3),false],[activeStart,activeEnd,true],[Math.max(a+gap,zero+3),width,false]];}
    else segments=[[0,a-gap,true],[a+gap,width,false]];
    this._segments.forEach((s,i)=>{const spec=segments[i];s.hidden=!spec||spec[1]<=spec[0];if(!spec)return;s.style.left=`${spec[0]}px`;s.style.width=`${Math.max(0,spec[1]-spec[0])}px`;s.toggleAttribute('data-active',spec[2]);s.style.borderRadius=spec[2]&&variant!=='range'?'var(--sx-track-radius) 4px 4px var(--sx-track-radius)':'4px var(--sx-track-radius) var(--sx-track-radius) 4px';});
    if(this._inputs.length===2){const midpoint=(a+b)/2;this._inputs[0].style.clipPath=`inset(0 ${Math.max(0,width-midpoint)}px 0 0)`;this._inputs[1].style.clipPath=`inset(0 0 0 ${midpoint}px)`;}
    this._handles.forEach((handle,i)=>{handle.style.left=`${i?b:a}px`;this._outputs[i].style.left=handle.style.left;this._outputs[i].textContent=this._steps.length?this._steps[+this._inputs[i].value]:this._inputs[i].value;});
    this._marks.replaceChildren();const stops=this._steps.length?this._steps.map((_,i)=>this._steps.length===1?0:i/(this._steps.length-1)):stopper==='both'?[0,1]:stopper==='start'?[0]:stopper==='end'?[1]:[];
    stops.forEach(position=>{const mark=make('span','sx-slider__stop'),point=x(position);mark.style.left=`${point}px`;mark.toggleAttribute('data-active',point>=activeStart&&point<=activeEnd);this._marks.append(mark);});
    const onActive=this._position>.8;this._icon.style.left=`${onActive?20:Math.max(20,width-20)}px`;this._icon.toggleAttribute('data-active',onActive);
  }
  get value(){const input=this._inputs?.[0];return input?(this._steps.length?this._steps[+input.value]:+input.value):attrNumber(this,'value',0);}
  set value(value){this.setAttribute('value',String(value));}
  focus(options){this._inputs?.[0]?.focus(options);}
}
export class AlvariumProgress extends ElementBase {
  static observedAttributes=['value','min','max','kind','behaviour','thickness','shape','seek','stop','paused','aria-label'];
  connectedCallback(){if(this._connected)return;this._connected=true;this.classList.add('sx-progress');this._position=0;this._abort=new AbortController();this._resize=new ResizeObserver(()=>this._draw(this._time??0));this._resize.observe(this);this._build();}
  disconnectedCallback(){this._loop?.();this._resize?.disconnect();this._abort?.abort();this._spring?.();this._connected=false;}
  attributeChangedCallback(name){if(!this._connected||this._building)return;if(name==='value'){this._animateValue();}else this._build();}
  _fraction(){const min=attrNumber(this,'min',0),max=attrNumber(this,'max',100);return clamp((attrNumber(this,'value',0)-min)/Math.max(.001,max-min),0,1);}
  _build(){this._building=true;this._loop?.();this.replaceChildren();this.dataset.style=this.getAttribute('kind')==='circular'?'circular':'linear';this.dataset.thickness=this.getAttribute('thickness')==='8'?'8':'4';this.dataset.shape=this.getAttribute('shape')==='wavy'?'wavy':'flat';this._indeterminate=this.getAttribute('behaviour')==='indeterminate';const seek=this.hasAttribute('seek')&&!this._indeterminate&&this.dataset.style==='linear';this.setAttribute('role',seek?'group':'progressbar');this.setAttribute('aria-label',this.getAttribute('aria-label')??'Progress');this.setAttribute('aria-valuemin',this.getAttribute('min')??'0');this.setAttribute('aria-valuemax',this.getAttribute('max')??'100');
    this._svg=svgNode('svg',{'aria-hidden':'true'});this._track=svgNode('path',{'data-part':'track'});this._path=svgNode('path',{'data-part':'active'});this._svg.append(this._track,this._path);this.append(this._svg);this._position=this._fraction();
    if(this.dataset.style==='linear'&&this.getAttribute('stop')!=='false'){this._stop=make('span','sx-progress__stop');this._stop.setAttribute('aria-hidden','true');this.append(this._stop);}else this._stop=null;
    if(seek){this._input=make('input');this._input.type='range';this._input.min=this.getAttribute('min')??'0';this._input.max=this.getAttribute('max')??'100';this._input.step='any';this._input.value=this.getAttribute('value')??'0';this._input.setAttribute('aria-label',this.getAttribute('aria-label')??'Seek');this.append(this._input);this._thumb=make('span','sx-progress__thumb');this._thumb.setAttribute('aria-hidden','true');this.append(this._thumb);
      const seekValue=()=>{this._seeking=true;this._position=(+this._input.value-+this._input.min)/Math.max(.001,+this._input.max-+this._input.min);this._draw(this._time??0);this.dispatchEvent(new CustomEvent('sx-seek',{bubbles:true,detail:{value:+this._input.value}}));};this._input.addEventListener('input',seekValue);this._input.addEventListener('change',()=>this._seeking=false);this._input.addEventListener('pointerdown',()=>this._spring?.());
    }else{this._input=null;this._thumb=null;}
    this._draw(0);if(this._indeterminate||this.dataset.shape==='wavy')this._loop=loop(this,time=>{this._time=time;this._draw(time);});this._building=false;
  }
  _animateValue(){const to=this._fraction();if(this._seeking){this._position=to;this._draw(this._time??0);return;}this._spring?.();this._spring=spring(value=>{this._position=clamp(value,0,1);this._draw(this._time??0);},{from:this._position,to,...motionProfile(this).fastSpatial});if(this._input)this._input.value=this.getAttribute('value');}
  _draw(time){if(!this._path)return;const thick=+this.dataset.thickness,wavy=this.dataset.shape==='wavy',circular=this.dataset.style==='circular',width=this.clientWidth,height=this.clientHeight;this._svg.setAttribute('viewBox',`0 0 ${width} ${height}`);this._track.setAttribute('stroke-width',thick);this._path.setAttribute('stroke-width',thick);
    if(this._indeterminate)this.removeAttribute('aria-valuenow');else this.setAttribute('aria-valuenow',String(attrNumber(this,'min',0)+this._position*(attrNumber(this,'max',100)-attrNumber(this,'min',0))));
    const wave=time/1000*Math.PI*2,center=height/2;
    const line=(from,to,waveOn)=>{if(to<=from)return '';let path='';const amplitude=waveOn?(height-thick)/2:0;for(let x=from;x<=to+1;x+=1){const xx=Math.min(x,to),y=center+Math.sin(xx/40*Math.PI*2-wave)*amplitude;path+=`${path?'L':'M'}${xx.toFixed(2)},${y.toFixed(2)}`;}return path;};
    if(circular){const radius=(Math.min(width,height)-thick)/2-(wavy?1.6:0),length=Math.PI*2*radius,gap=4/length*Math.PI*2;
      const arc=(start,end,active)=>{if(end<=start)return '';let path='';const count=Math.max(2,Math.ceil((end-start)*radius*2));for(let i=0;i<=count;i++){const angle=start+(end-start)*i/count-Math.PI/2,r=radius+(active&&wavy?Math.sin((angle+Math.PI/2)*radius/15*Math.PI*2-wave)*1.6:0);path+=`${i?'L':'M'}${(width/2+Math.cos(angle)*r).toFixed(3)},${(height/2+Math.sin(angle)*r).toFixed(3)}`;}return path;};
      if(this._indeterminate){const travel=time/2000*Math.PI*2,portion=.125+.375*(.5-.5*Math.cos(time/2000*Math.PI*2)),start=travel;this._path.setAttribute('d',arc(start,start+portion*Math.PI*2,true));this._track.setAttribute('d',arc(start+portion*Math.PI*2+gap,start+Math.PI*2-gap,false));}
      else{const end=this._position*(Math.PI*2-gap);this._path.setAttribute('d',arc(0,end,true));this._track.setAttribute('d',arc(Math.min(Math.PI*2-gap,end+gap),Math.PI*2-gap,false));}
    }else{const half=thick/2,available=Math.max(0,width-thick);let start=half,end=half+available*this._position;
      if(this._indeterminate){const cycle=time%3250;if(cycle<250){end=half+available*.125*(cycle/250)**2;}else if(cycle<2250){const t=(cycle-250)/2000,e=t*t*(3-2*t),span=.125+.375*Math.sin(Math.PI*t);start=half+available*e;end=start+available*span;}else{start=width;end=width;}end=Math.min(width-half,end);}
      this._path.setAttribute('d',line(start,end,wavy));const before=start>half?line(half,start-4-thick/2,false):'',after=end<width-half?line(end+4+thick/2,width-half,false):'';this._track.setAttribute('d',before+after);
      if(this._thumb)this._thumb.style.left=`${end}px`;if(this._stop)this._stop.hidden=end>=width-6;
    }
  }
  get value(){return attrNumber(this,'value',0);}set value(value){this.setAttribute('value',String(value));}
}
const loadingNames=['9-sided-cookie','pentagon','pill','sunny','4-sided-cookie','oval','soft-burst'];
let loadingFrames;
function frames(){if(loadingFrames)return loadingFrames;const normalized=loadingNames.map(name=>{const points=outlines[name],r=Math.max(...points.map(p=>Math.hypot(...p)));return points.map(p=>[p[0]/r,p[1]/r]);});const result=[normalized[0]];for(let n=1;n<=normalized.length;n++){const source=result.at(-1),target=normalized[n%normalized.length];let best=0,distance=Infinity;for(let offset=0;offset<target.length;offset++){let sum=0;for(let i=0;i<source.length;i++){const p=target[(i+offset)%target.length];sum+=(source[i][0]-p[0])**2+(source[i][1]-p[1])**2;if(sum>=distance)break;}if(sum<distance){distance=sum;best=offset;}}result.push(target.map((_,i)=>target[(i+best)%target.length]));}return loadingFrames=result;}
export class AlvariumLoading extends ElementBase {
  static observedAttributes=['size','contained','paused'];
  connectedCallback(){if(this._connected)return;this._connected=true;this.classList.add('sx-loading');this.setAttribute('role','progressbar');if(!this.hasAttribute('aria-label'))this.setAttribute('aria-label','Loading');this._svg=svgNode('svg',{viewBox:'-1.2 -1.2 2.4 2.4','aria-hidden':'true'});this._path=svgNode('path');this._svg.append(this._path);this.replaceChildren(this._svg);this._configure();}
  disconnectedCallback(){this._loop?.();this._connected=false;}
  attributeChangedCallback(){if(this._connected)this._configure();}
  _configure(){this.style.setProperty('--sx-loading-size',`${clamp(attrNumber(this,'size',28),8,320)}px`);this._loop?.();this._loop=loop(this,time=>{
    const settings=tokens.motion.loading,elapsed=time%settings.cycleDuration,index=Math.floor(time/settings.cycleDuration)%loadingNames.length,sequence=frames(),from=sequence[index],to=sequence[index+1];
    const raw=springAt(elapsed/1000,{stiffness:settings.stiffness,damping:settings.damping})/springAt(settings.cycleDuration/1000,{stiffness:settings.stiffness,damping:settings.damping}),morph=clamp(raw,0,1),overshoot=Math.exp(-settings.damping*Math.PI/Math.sqrt(1-settings.damping**2)),scale=1+(settings.peakScale-1)*clamp((raw-1)/overshoot,0,1),rotation=time*360/settings.rotationDuration+Math.floor(time/settings.cycleDuration)*90+raw*90;
    this._path.setAttribute('d',from.map((p,i)=>`${i?'L':'M'}${p[0]+(to[i][0]-p[0])*morph},${p[1]+(to[i][1]-p[1])*morph}`).join('')+'Z');this._svg.style.transform=`rotate(${rotation}deg) scale(${scale})`;
  });}
}
if(globalThis.customElements){for(const [name,type] of [['alvarium-slider',AlvariumSlider],['alvarium-progress',AlvariumProgress],['alvarium-loading',AlvariumLoading]])if(!customElements.get(name))customElements.define(name,type);}
let snackbarQueue=[],snackbarActive=false;
export function notify(message,{action,label='Undo',timeout=5000}={}){
  snackbarQueue.push({message:String(message),action,label,timeout:Math.max(4000,timeout)});showSnackbar();
}
function showSnackbar(){if(snackbarActive||!snackbarQueue.length)return;snackbarActive=true;const entry=snackbarQueue.shift(),node=make('div','sx-snackbar'),text=make('span');node.setAttribute('role','status');text.textContent=entry.message;node.append(text);const host=document.querySelector('.sx')??document.body;host.append(node);let timer;
  const close=()=>{clearTimeout(timer);node.remove();snackbarActive=false;showSnackbar();};if(entry.action){const button=make('button');button.type='button';button.textContent=entry.label;button.addEventListener('click',()=>{entry.action();close();},{once:true});node.append(button);}
  const resume=()=>{clearTimeout(timer);timer=setTimeout(close,entry.timeout);};node.addEventListener('pointerenter',()=>clearTimeout(timer));node.addEventListener('pointerleave',resume);node.addEventListener('focusin',()=>clearTimeout(timer));node.addEventListener('focusout',resume);resume();
}
/** Enhance declarative menus, tabs, dialogs, toggles and tooltips. Returns cleanup. */
export function init(root=document){
  initializedRoots.get(root)?.();
  const controller=new AbortController(),signal=controller.signal;let menu=null,menuTrigger=null,tooltip=null,tooltipOwner=null,tooltipTimer;
  const on=(target,type,handler)=>target.addEventListener(type,handler,{signal});
  const closeMenu=(restore=false)=>{if(!menu)return;menu.hidden=true;menuTrigger?.setAttribute('aria-expanded','false');if(restore)menuTrigger?.focus();menu=null;};
  const openMenu=trigger=>{closeMenu();menu=document.getElementById(trigger.dataset.sxMenu);if(!menu)return;menuTrigger=trigger;menu.hidden=false;trigger.setAttribute('aria-haspopup','menu');trigger.setAttribute('aria-expanded','true');const r=trigger.getBoundingClientRect(),box=menu.getBoundingClientRect();menu.style.left=`${clamp(r.left,8,innerWidth-box.width-8)}px`;menu.style.top=`${r.bottom+4+box.height>innerHeight?Math.max(8,r.top-box.height-4):r.bottom+4}px`;menu.querySelector('[role^=menuitem]:not(:disabled)')?.focus();};
  const activateTab=tab=>{const list=tab.closest('[role=tablist]');if(!list||tab.disabled)return;for(const sibling of list.querySelectorAll('[role=tab]')){const active=sibling===tab;sibling.setAttribute('aria-selected',active);sibling.tabIndex=active?0:-1;const panel=document.getElementById(sibling.getAttribute('aria-controls'));if(panel)panel.hidden=!active;}tab.dispatchEvent(new CustomEvent('sx-tab-change',{bubbles:true,detail:{id:tab.id}}));};
  const hideTooltip=()=>{clearTimeout(tooltipTimer);if(tooltip){tooltipOwner?.setAttribute('aria-describedby',(tooltipOwner.getAttribute('aria-describedby')??'').split(' ').filter(id=>id!==tooltip.id).join(' '));tooltip.remove();tooltip=null;tooltipOwner=null;}};
  const showTooltip=owner=>{if(tooltipOwner===owner)return;hideTooltip();tooltipOwner=owner;tooltip=make('div','sx-tooltip');tooltip.id='sx-tooltip-'+(++tooltipSequence);tooltip.role='tooltip';tooltip.textContent=owner.dataset.sxTooltip;owner.setAttribute('aria-describedby',[owner.getAttribute('aria-describedby'),tooltip.id].filter(Boolean).join(' '));(document.querySelector('.sx')??document.body).append(tooltip);const r=owner.getBoundingClientRect(),b=tooltip.getBoundingClientRect(),gap=owner.dataset.sxTooltipBoundary==='none'?8:4;tooltip.style.left=`${clamp(r.left+(r.width-b.width)/2,8,innerWidth-b.width-8)}px`;tooltip.style.top=`${r.top-b.height-gap>=8?r.top-b.height-gap:r.bottom+gap}px`;};
  const delayedHide=()=>{clearTimeout(tooltipTimer);tooltipTimer=setTimeout(()=>{if(tooltip)tooltip.setAttribute('data-exiting','');tooltipTimer=setTimeout(hideTooltip,tokens.motion.durations.durationShort2);},1500);};
  on(root,'click',event=>{const target=event.target instanceof Element?event.target:null;if(!target)return;
    const trigger=target.closest('[data-sx-menu]');if(trigger){event.preventDefault();menuTrigger===trigger&&menu&&!menu.hidden?closeMenu(true):openMenu(trigger);return;}
    if(menu&&!menu.contains(target))closeMenu();else if(menu&&target.closest('[role^=menuitem]'))closeMenu(true);
    const opener=target.closest('[data-sx-dialog]');if(opener){const dialog=document.getElementById(opener.dataset.sxDialog);if(dialog instanceof HTMLDialogElement&&!dialog.open)dialog.showModal();}
    const closer=target.closest('[data-sx-close]');if(closer)closer.closest('dialog')?.close();
    const tab=target.closest('[role=tab]');if(tab)activateTab(tab);
    const toggle=target.closest('[data-sx-toggle]');if(toggle&&!toggle.disabled){const group=toggle.closest('[data-exclusive]'),pressed=toggle.getAttribute('aria-pressed')!=='true';if(group){for(const button of group.querySelectorAll('[data-sx-toggle]'))button.setAttribute('aria-pressed',String(button===toggle));}else toggle.setAttribute('aria-pressed',String(pressed));}
    if(target instanceof HTMLDialogElement){const r=target.getBoundingClientRect();if(event.clientX<r.left||event.clientX>r.right||event.clientY<r.top||event.clientY>r.bottom)target.close();}
  });
  on(root,'keydown',event=>{const target=event.target instanceof Element?event.target:null;if(!target)return;
    if(event.key==='Escape'){hideTooltip();if(menu){closeMenu(true);event.preventDefault();}}
    if(target.closest('[data-sx-menu]')&&event.key==='ArrowDown'){openMenu(target.closest('[data-sx-menu]'));event.preventDefault();}
    if(menu&&menu.contains(target)&&['ArrowDown','ArrowUp','Home','End'].includes(event.key)){const items=[...menu.querySelectorAll('[role^=menuitem]:not(:disabled)')],index=items.indexOf(target.closest('[role^=menuitem]'));items[event.key==='Home'?0:event.key==='End'?items.length-1:(index+(event.key==='ArrowDown'?1:-1)+items.length)%items.length]?.focus();event.preventDefault();}
    const tab=target.closest('[role=tab]');if(tab&&['ArrowLeft','ArrowRight','Home','End'].includes(event.key)){const tabs=[...tab.closest('[role=tablist]').querySelectorAll('[role=tab]:not(:disabled)')],i=tabs.indexOf(tab),next=tabs[event.key==='Home'?0:event.key==='End'?tabs.length-1:(i+(event.key==='ArrowRight'?1:-1)+tabs.length)%tabs.length];next?.focus();activateTab(next);event.preventDefault();}
  });
  on(root,'pointerover',event=>{const owner=event.target.closest?.('[data-sx-tooltip]');if(owner){clearTimeout(tooltipTimer);showTooltip(owner);}});
  on(root,'pointerout',event=>{if(tooltipOwner&&!tooltipOwner.contains(event.relatedTarget))delayedHide();});
  on(root,'focusin',event=>{const owner=event.target.closest?.('[data-sx-tooltip]');if(owner)showTooltip(owner);});on(root,'focusout',()=>{if(tooltip)delayedHide();});
  on(window,'resize',()=>{closeMenu();hideTooltip();});on(window,'scroll',()=>{closeMenu();hideTooltip();});
  const media=matchMedia('(prefers-color-scheme:dark)');on(media,'change',()=>{const target=document.documentElement;if(!target.dataset.sxTheme&&savedPalettes.has(target))applyPalette(savedPalettes.get(target),{target});});
  const dispose=()=>{controller.abort();closeMenu();hideTooltip();if(initializedRoots.get(root)===dispose)initializedRoots.delete(root);};initializedRoots.set(root,dispose);return dispose;
}
