export function animateActualCounts(root, {duration=480, reduced=false}={}) {
  if (!root || reduced || document.hidden) return;
  const nodes=[...root.querySelectorAll('[data-motion-count]')];
  const counts=nodes.map(node=>({node,value:Number(node.dataset.motionCount)})).filter(({value})=>Number.isSafeInteger(value)&&value>=0&&value<=9999);
  if (!counts.length) return;
  const start=performance.now();
  let frame;
  const step=now=>{
    if (!root.isConnected) return;
    if (document.hidden) { for (const {node,value} of counts) node.textContent=String(value); return; }
    const progress=Math.min(1,(now-start)/duration);
    const eased=1-(1-progress)**3;
    for (const {node,value} of counts) node.textContent=progress===1?String(value):String(Math.round(value*eased));
    if (progress<1) frame=requestAnimationFrame(step);
  };
  frame=requestAnimationFrame(step);
  return ()=>{cancelAnimationFrame(frame);for(const {node,value} of counts)node.textContent=String(value);};
}
