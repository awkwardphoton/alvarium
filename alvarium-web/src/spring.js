import {tokens} from './tokens.js';
/** Unit-mass spring with physical stiffness k and damping ratio zeta.
 * x'' + 2*zeta*sqrt(k)*x' + k*(x-target)=0. Exact solution, no frame-step drift. */
export function springAt(time,{from=0,to=1,velocity=0,stiffness=700,damping=.9}={}) {
  const w=Math.sqrt(stiffness),y=from-to;
  if(damping<1){const wd=w*Math.sqrt(1-damping*damping),b=(velocity+damping*w*y)/wd,e=Math.exp(-damping*w*time);return to+e*(y*Math.cos(wd*time)+b*Math.sin(wd*time));}
  if(Math.abs(damping-1)<1e-6)return to+(y+(velocity+w*y)*time)*Math.exp(-w*time);
  const r1=-w*(damping-Math.sqrt(damping*damping-1)),r2=-w*(damping+Math.sqrt(damping*damping-1));
  const a=(velocity-r2*y)/(r1-r2),b=y-a;return to+a*Math.exp(r1*time)+b*Math.exp(r2*time);
}
export function spring(update,options={}) {
  const {from=0,to=1,signal,onComplete,stiffness=700,damping=.9}=options;
  let frame,start,stopped=false;
  const stop=()=>{stopped=true;cancelAnimationFrame(frame);signal?.removeEventListener('abort',stop);};
  if(signal?.aborted)return stop;
  signal?.addEventListener('abort',stop,{once:true});
  if(matchMedia('(prefers-reduced-motion: reduce)').matches){update(to);onComplete?.();stop();return stop;}
  const tick=now=>{if(stopped)return;start??=now;const t=(now-start)/1000,x=springAt(t,{...options,stiffness,damping});update(x);
    const next=springAt(t+.001,{...options,stiffness,damping});
    if((Math.abs(to-x)<.0001 && Math.abs((next-x)/.001)<.001)||t>5){update(to);onComplete?.();stop();}else frame=requestAnimationFrame(tick);};
  frame=requestAnimationFrame(tick);return stop;
}
export function motionProfile(element=document.documentElement){return tokens.motion.springs[element.closest?.('[data-sx-motion]')?.dataset.sxMotion==='expressive'?'expressive':'standard'];}
