// The little hero at the bottom of the page. Tap, and they fly off to look closer.

const INK = 'stroke="currentColor" stroke-opacity=".75" stroke-width="1" fill="none" stroke-linecap="round" stroke-linejoin="round"';
const clamp = x => Math.min(1, Math.max(0, x));
const ease = p => p * p * (3 - 2 * p);
const FLY = 1.6, BACK = 1.3;

/** Drawn on a 100 x 120 grid. t in seconds, d from 0 (hovering) to 1 (gone). */
function figure(t, d, cape, suit) {
  const f = Math.sin(t * 2.2) * 3, g = Math.sin(t * 2.2 + 1.1) * 4.5, s = 1 + d * .5;
  const c = `M45 36C36 42 ${27 + f * .4} ${50 + f} ${21 + f * .6} ${62 + f}C${16 + g * .5} ${72 + g} ${13 + g} ${80 + g * s} ${7 + g * .8} ${88 + g * s}C${15 + g * .5} ${89 + g} ${19 + f} ${93 + g} ${24 + f} ${98 + g * s}C${28 + f} ${94 + f} ${32 + f} ${93 + f} ${37 + f * .6} ${94 + f}C40 82 42 68 43 57C41.6 50 41.4 42 43.6 35.4Z`;
  const fold = `M42 42C35 54 ${29 + f * .6} ${70 + f} ${24 + f} ${84 + g}M41.6 56C40 66 ${37 + f * .4} ${74 + f} ${34 + f * .6} ${86 + f}`;
  const torso = 'M43 35C41 43 42 50 43 57L57 57C58 50 59 43 57 35C53 33 47 33 43 35Z';
  const legs = 'M43 57C42 68 44 78 46 87L51 87C51 78 51 70 51 63C53 70 56 77 60 83L65 80C61 72 58 65 57 57Z';
  const boots = 'M45.6 82C46 87 46 91 46 95C49 97 53 96 54 94C52 91 51 87 51 82ZM58 78.6C60 82 62 86 64 90C67 90 70 88 70 86C67 83 65 80 63 76.4Z';
  const heart = 'M50 49.5C46.8 47 45.4 45 46 43C46.8 41 49.2 41.2 50 43.2C50.8 41.2 53.2 41 54 43C54.6 45 53.2 47 50 49.5Z';
  return `<g filter="url(#hero-wash)"><path d="${c}" fill="${cape}" opacity=".62"/><path d="${torso}" fill="${suit}" opacity=".42"/><path d="${legs}" fill="${suit}" opacity=".36"/><path d="${boots}" fill="${cape}" opacity=".6"/><path d="M42 22C40 13 46 9 54 11C60 12 61 17 59 21C54 17 48 17 42 22Z" fill="#6b4a3c" opacity=".55"/></g>
<path d="${c}" ${INK}/><path d="${fold}" ${INK} opacity=".45"/><path d="${torso}" ${INK}/><path d="${legs}" ${INK}/><path d="${boots}" ${INK}/>
<path d="M42.6 55.2C47 56.6 53 56.6 57.5 55.2" ${INK}/>
<path d="${heart}" fill="#c9604f" fill-opacity=".8" stroke="currentColor" stroke-opacity=".6" stroke-width=".7"/>
<path d="M57 37C63 35 67 29 71 21M57.5 42C65 39 70 32 74 23" ${INK}/><circle cx="73.5" cy="18.5" r="3.6" ${INK}/><path d="M71.6 17.4C73 18.6 74.6 18.6 76 17.8" ${INK} opacity=".6"/>
<path d="M43 37C36 41 33 46 35 50C37 53 40 53 43 53M42.4 42C39.6 44 38.4 46 39 48C40 49.4 41.4 49.6 42.6 49.6" ${INK}/>
<circle cx="50" cy="23" r="9.6" ${INK}/><path d="M41 21C39 13 46 7.5 54 10C58 8.6 61 10.6 62 9.4C62.4 13 61 16 59 19.4C55 15.6 48 15.4 41 21Z" ${INK}/>
<path d="M40.8 21.4C46 19.4 54 19.4 59.4 21.2C59.8 24 58 26.4 55 26C53 25.8 52 24.4 50.6 24.4C49.2 24.4 48.2 25.8 46 26C43 26.4 40.6 24.6 40.8 21.4Z" fill="${cape}" fill-opacity=".5" stroke="currentColor" stroke-opacity=".75" stroke-width=".9"/>
<path d="M44.4 23.4Q46 21.8 47.6 23.4M53 23.4Q54.6 21.8 56.2 23.4M48 28.6Q50.4 30.6 52.8 28.6" ${INK}/>
<path d="M42.6 27.4q.8 1 1.9.8M56 28.2q1.1.2 1.9-.8" stroke="#d97f7f" stroke-opacity=".7" stroke-width="1.1" fill="none" stroke-linecap="round"/>`;
}

const RING = [[20, 40, 6], [6, 88, 4], [32, 152, 5], [142, 26, 5], [162, 74, 7], [150, 130, 4], [66, 8, 4], [120, 170, 5]];
const star = (x, y, r, o) => `<path d="M${x} ${y - r}V${y + r}M${x - r} ${y}H${x + r}" stroke="#e2ae52" stroke-width="1.3" stroke-linecap="round" opacity="${Math.max(0, o)}"/>`;

function scene(t, d, leaving, cape, suit, cheer) {
  const bob = Math.sin(t * 2 * Math.PI / 3.6) * 4, sway = Math.sin(t * 2 * Math.PI / 3.6 + .8) * 4;
  // a small crouch, then up and away in a soft arc; back down the same way
  const crouch = leaving ? 9 * Math.sin(Math.PI * clamp(d / .18)) : 0;
  const x = 95 * d * d, y = bob * (1 - d) + crouch - 190 * Math.pow(clamp((d - .08) / .92), 1.5);
  let out = '';
  for (let i = 0; i < 4; i++) {
    const ph = (t / 3.6 + i / 4) % 1, o = (ph < .2 ? ph / .2 : 1 - ph) * .8;
    out += star(22 + i * 36 + Math.sin(i * 9) * 10, 120 - ph * 70 + (i % 2) * 16, 2.2 + (i % 2), o * (1 - d));
  }
  // a job taken on: a ring of stars, brighter and dimmer in turn
  if (cheer) for (const [i, [x, y, r]] of RING.entries()) out += star(x, y, r, (.75 + .25 * Math.sin(t * 2 + i)) * (1 - d));
  if (leaving) {
    for (let i = 1; i < 7; i++) {
      const q = clamp(d * 1.35 - i * .09);
      if (q > 0 && q < 1) out += star(80 + 57 * q * q + (i % 2 ? 7 : -7), 150 - 120 * q + i * 4, 3, 1 - q);
    }
    if (d > .05) {
      const q = clamp((d - .05) / .8), size = .55 + .6 * q;
      for (const m of [-1, 1]) out += `<g transform="translate(${80 + m * (10 + 34 * q)} 176) scale(${m * size} ${size})" opacity="${1 - q}"><path d="M-14 6C-19 6-20-1-14-2C-14-9-4-11-1-5C4-9 11-5 9 0C15 0 15 6 10 6Z" fill="#fffaf2" stroke="#1f1b17" stroke-opacity=".5" stroke-linejoin="round"/></g>`;
    }
  }
  return `<defs><filter id="hero-wash" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="1.1"/></filter></defs>${out}<g opacity="${d < .7 ? 1 : 1 - (d - .7) / .3}" transform="translate(${28 + x} ${50 + y}) scale(${1.12 * (1 - .3 * d)}) rotate(${10 + sway * (1 - d) + 22 * d} 50 60)">${figure(t, d, cape, suit)}</g>`;
}

/** Draws into `svg` inside `button`. Resolves nothing: call `back()` when the page they opened closes. */
export function mountHero(button, svg, onLanding) {
  let colors = ['#c9705a', '#7fa3a8'], mode = 'idle', cheer = false, since = 0, visible = true, last = 0;
  const calm = matchMedia('(prefers-reduced-motion: reduce)');
  const draw = (t, d = 0, leaving = false) => { svg.innerHTML = scene(t, d, leaving, ...colors, cheer); };

  const frame = now => {
    requestAnimationFrame(frame);
    if (calm.matches || !visible || now - last < 30) return;
    last = now;
    const t = now / 1000, p = (now - since) / 1000;
    if (mode === 'leaving') {
      draw(t, ease(clamp(p / FLY)), true);
      if (p >= FLY) { mode = 'away'; onLanding(); }
    } else if (mode === 'returning') {
      const q = clamp(p / BACK);
      draw(t, (1 - q) * (1 - q));
      if (q === 1) mode = 'idle';
    } else if (mode === 'idle') draw(t);
  };

  button.addEventListener('click', () => {
    if (mode !== 'idle') return;
    if (calm.matches) {
      mode = 'away';
      button.classList.add('faded');
      setTimeout(onLanding, 250);
    } else { mode = 'leaving'; since = performance.now(); }
  });
  new IntersectionObserver(([e]) => { visible = e.isIntersecting; }).observe(button);
  draw(.6);
  requestAnimationFrame(frame);

  return {
    paint(cape, suit) { colors = [cape, suit]; if (calm.matches) draw(.6); },
    cheer(on) { cheer = on; if (calm.matches) draw(.6); },
    back() {
      if (mode !== 'away') return;
      button.classList.remove('faded');
      mode = calm.matches ? 'idle' : 'returning';
      since = performance.now();
    },
  };
}
