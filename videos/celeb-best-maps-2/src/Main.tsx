import React from 'react';
import {
  AbsoluteFill, Img, OffthreadVideo, Sequence, continueRender, delayRender,
  interpolate, spring, staticFile, useCurrentFrame, useVideoConfig, Easing,
} from 'remotion';
import { AVATAR_ROW, CARDS, Card, DURATION_S, FPS, HIGHLIGHT, HOOK, ICONS, IMPACTS, Icon, MAP_TITLES, MapTitle, Mark, RATINGS, Rating, SCOREBOARD, SHOTS, SWIPES, SWIPE_DUR, TYPE_DEMO } from './plan';
import { WORDS } from './words';
import { SR } from './sr';

const W = 1080, H = 1920;
const RED = '#F80304';
const f = (s: number) => Math.round(s * FPS);
const f30 = (s: number) => s * 30; // seconds → 30-fps-equivalent frames (animation clock)
const useFrame30 = () => (useCurrentFrame() * 30) / FPS;

// ---------- font ----------
const fontHandle = delayRender('font');
const face = new FontFace('Tajawal', `url(${staticFile('fonts/tajawal-arabic-900-normal.woff2')})`, { weight: '900', unicodeRange: 'U+0600-06FF, U+0750-077F, U+08A0-08FF, U+FB50-FDFF, U+FE70-FEFF, U+200C-200E' });
const faceLatin = new FontFace('Tajawal', `url(${staticFile('fonts/tajawal-latin-900-normal.woff2')})`, { weight: '900', unicodeRange: 'U+0000-00FF, U+0131, U+0152-0153, U+2000-206F, U+2212' });
Promise.all([face.load(), faceLatin.load()]).then((ff) => { ff.forEach((x) => (document as any).fonts.add(x)); continueRender(fontHandle); });

// ---------- background shots ----------
const Shots: React.FC = () => {
  const frame = useFrame30();
  return (
    <>
      {SHOTS.map((s, i) => {
        const len = f30(s.to) - f30(s.from);
        const local = frame - f30(s.from);
        const z = interpolate(local, [0, len], [s.z0, s.z1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
        // hook → story: 3-frame dissolve into shot 1
        const fadeIn = false ? interpolate(local, [-3, 0], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' }) : 1;
        const from = false ? f(s.from) - 3 : f(s.from);
        return (
          <Sequence key={i} from={from} durationInFrames={f(s.to) - from} layout="none">
            <AbsoluteFill style={{ opacity: fadeIn, overflow: 'hidden' }}>
              <OffthreadVideo
                src={staticFile(SR[i] ?? s.video)}
                startFrom={SR[i] ? 0 : f(s.src) - (f(s.from) - from)}
                muted
                style={{
                  width: W, height: H, transform: `scale(${z})`,
                  filter: s.dark ? `brightness(${interpolate(local, [0, 8], [1, 0.42], { extrapolateRight: 'clamp' })}) blur(${interpolate(local, [0, 8], [0, 7], { extrapolateRight: 'clamp' })}px)` : undefined,
                }}
              />
            </AbsoluteFill>
          </Sequence>
        );
      })}
    </>
  );
};

// ---------- one-word captions ----------
const Caption: React.FC = () => {
  const frame = useFrame30();
  const t = frame / 30;
  const w = WORDS.find((x) => t >= x.start && t < x.show_until);
  if (!w) return null;
  const local = frame - f30(w.start);
  const sc = interpolate(local, [0, 3], [1.12, 1], { extrapolateRight: 'clamp' });
  return (
    <AbsoluteFill style={{ justifyContent: 'center', alignItems: 'center' }}>
      <div style={{
        fontFamily: 'Tajawal', fontWeight: 900, fontSize: 64, color: (HIGHLIGHT as readonly string[]).includes(w.word) ? '#FFD400' : '#fff', direction: 'rtl',
        transform: `scale(${sc})`, lineHeight: 1.2, whiteSpace: 'nowrap',
        textShadow: '3px 4px 4px rgba(0,0,0,0.78), 0 0 10px rgba(0,0,0,0.45)',
      }}>{w.word}</div>
    </AbsoluteFill>
  );
};

// ---------- icons (sticker style, pop in / out) ----------
const IconSticker: React.FC<{ icon: Icon }> = ({ icon }) => {
  const frame = useFrame30();

  const len = f30(icon.until) - f30(icon.at);
  const inS = spring({ frame, fps: 30, config: { damping: 9, stiffness: 180, mass: 0.6 } });
  const out = interpolate(frame, [len - 5, len], [1, 0], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const wobble = Math.sin(frame / 6) * 4;
  const size = icon.size ?? 220;
  const cy = (icon.y ?? 0.34) * H;
  const outline = 'drop-shadow(3px 0 0 #fff) drop-shadow(-3px 0 0 #fff) drop-shadow(0 3px 0 #fff) drop-shadow(0 -3px 0 #fff) drop-shadow(0 10px 14px rgba(0,0,0,0.55))';
  return (
    <div style={{
      position: 'absolute', left: W / 2 + (icon.x ?? 0) - size / 2, top: cy - size / 2, width: size, height: size,
      transform: `scale(${inS * out}) rotate(${(1 - inS) * -25 + wobble}deg)`, filter: outline,
    }}>
      <Img src={staticFile(`icons/${icon.name}`)} style={{ width: '100%', height: '100%' }} />
    </div>
  );
};

// ---------- proof cards ----------
const ProofCard: React.FC<{ card: Card }> = ({ card }) => {
  const frame = useFrame30();
  const len = f30(card.until) - f30(card.at);
  const sc = interpolate(frame, [0, 3, 6], [0.88, 1.05, 1], { extrapolateRight: 'clamp', easing: Easing.out(Easing.quad) });
  const op = Math.min(interpolate(frame, [0, 2], [0, 1], { extrapolateRight: 'clamp' }),
    interpolate(frame, [len - 6, len], [1, 0], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' }));
  let inner: React.ReactNode = card.src.endsWith('.mp4')
    ? <OffthreadVideo src={staticFile(card.src)} muted style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
    : <Img src={staticFile(card.src)} style={{ width: '100%', height: '100%', objectFit: 'cover' }} />;
  if (card.scroll) {
    // tall screenshot: show it in a window and scroll down slowly
    const imgH = card.w * (card.aspect ?? 1);
    const y = interpolate(frame, [12, len - 10], [0, -(imgH - card.h)], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: Easing.inOut(Easing.cubic) });
    inner = <Img src={staticFile(card.src)} style={{ width: card.w, height: imgH, transform: `translateY(${y}px)` }} />;
  }
  return (
    <div style={{
      position: 'absolute', left: (W - card.w) / 2, top: card.cy * H - card.h / 2, width: card.w, height: card.h,
      borderRadius: 34, overflow: 'hidden', transform: `scale(${sc})`, opacity: op,
      boxShadow: '0 18px 50px rgba(0,0,0,0.6)', background: '#111',
    }}>{inner}</div>
  );
};

// ---------- red hook graphic (circle + arrow + text) ----------
const HookMark: React.FC<{ cx: number; cy: number; rx: number; ry: number; text: string; tx: number; ty: number; arrow: string; textSize?: number }> = (p) => {
  const frame = useFrame30();
  const circ = 2 * Math.PI * Math.sqrt((p.rx * p.rx + p.ry * p.ry) / 2);
  const draw = interpolate(frame, [0, 6], [circ, 0], { extrapolateRight: 'clamp', easing: Easing.out(Easing.cubic) });
  const arrowDraw = interpolate(frame, [3, 9], [1, 0], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const txt = interpolate(frame, [0, 3, 5], [0.6, 1.1, 1], { extrapolateRight: 'clamp' });
  return (
    <AbsoluteFill>
      <svg width={W} height={H} style={{ position: 'absolute', filter: 'drop-shadow(0 4px 6px rgba(0,0,0,0.45))' }}>
        <ellipse cx={p.cx} cy={p.cy} rx={p.rx} ry={p.ry} fill="none" stroke={RED} strokeWidth={20}
          strokeDasharray={circ} strokeDashoffset={draw} strokeLinecap="round" />
        <path d={p.arrow} fill="none" stroke={RED} strokeWidth={18} strokeLinecap="round" strokeLinejoin="round"
          pathLength={1} strokeDasharray={1} strokeDashoffset={arrowDraw} />
      </svg>
      <div style={{
        position: 'absolute', left: 0, width: W, top: p.ty, textAlign: 'center', direction: /[\u0600-\u06FF]/.test(p.text) ? 'rtl' : 'ltr',
        fontFamily: 'Tajawal', fontWeight: 900, fontSize: p.textSize ?? 104, color: RED, whiteSpace: 'nowrap',
        WebkitTextStroke: '3px #fff', paintOrder: 'stroke fill', transform: `translateX(${p.tx}px) scale(${txt})`,
        textShadow: '0 6px 10px rgba(0,0,0,0.55)',
      }}>{p.text}</div>
    </AbsoluteFill>
  );
};

// arrow path helper: curved shaft from (x1,y1) to (x2,y2) with a head at the end
const arrowPath = (x1: number, y1: number, cx: number, cy: number, x2: number, y2: number) => {
  const a = Math.atan2(y2 - cy, x2 - cx), L = 46, s = 0.55;
  const h1 = [x2 - L * Math.cos(a - s), y2 - L * Math.sin(a - s)], h2 = [x2 - L * Math.cos(a + s), y2 - L * Math.sin(a + s)];
  return `M${x1} ${y1} Q${cx} ${cy} ${x2} ${y2} M${h1[0]} ${h1[1]} L${x2} ${y2} L${h2[0]} ${h2[1]}`;
};

// ---------- our own swipe transition: warm diagonal streaks ----------
const Swipe: React.FC = () => {
  const frame = useFrame30();
  const len = f30(SWIPE_DUR);
  const bands = [0, 1, 2, 3, 4];
  const colors = ['#FF3D00', '#FF7A00', '#FFB300', '#FF5500', '#FFD54F'];
  return (
    <AbsoluteFill style={{ overflow: 'hidden' }}>
      {bands.map((b) => {
        const delay = b * 1.2;
        const x = interpolate(frame, [delay, delay + len - 4], [W * 1.6, -W * 1.9], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: Easing.inOut(Easing.cubic) });
        return (
          <div key={b} style={{
            position: 'absolute', top: -400, left: x, width: W * 1.05, height: H + 800,
            transform: 'skewX(-24deg)', background: `linear-gradient(90deg, transparent, ${colors[b]} 18%, ${colors[b]} 82%, transparent)`,
            opacity: 0.96, boxShadow: `0 0 60px ${colors[b]}`,
          }} />
        );
      })}
    </AbsoluteFill>
  );
};

// ---------- red circle on a card's detail (e.g. the map name in a chat) ----------
const CardMark: React.FC<{ card: Card; mark: Mark }> = ({ card, mark }) => {
  const k = card.w / card.iw;
  const left = (W - card.w) / 2, top = card.cy * H - card.h / 2;
  const cx = left + mark.x * k, cy = top + mark.y * k;
  const ty = Math.max(150, Math.min(top - 340, 0.36 * H));
  return (
    <HookMark cx={cx} cy={cy} rx={mark.rx * k + 14} ry={mark.ry * k + 10} text={mark.text} tx={0} ty={ty} textSize={84}
      arrow={arrowPath(W / 2 + 160, ty + 120, Math.min(W - 80, cx + mark.rx * k + 120), (ty + 120 + cy) / 2, cx + mark.rx * k * 0.7, cy - mark.ry * k - 6)} />
  );
};

// ---------- hook: a card with a red circle (0 → HOOK.until) ----------
const Opening: React.FC = () => {
  const frame = useFrame30();
  const len = f30(HOOK.until);
  const cw = 1000, k = cw / HOOK.iw, ch = Math.round(HOOK.ih * k);
  const left = (W - cw) / 2, top = 0.56 * H - ch / 2;
  const pop = interpolate(frame, [0, 3, 6], [0.86, 1.05, 1], { extrapolateRight: 'clamp', easing: Easing.out(Easing.quad) });
  const drift = interpolate(frame, [0, len], [1, 1.04]);
  const hx = W / 2 + (left + HOOK.x * k - W / 2) * drift, hy = 0.56 * H + (top + HOOK.y * k - 0.56 * H) * drift;
  return (
    <AbsoluteFill style={{ background: '#0b0806' }}>
      <AbsoluteFill style={{ overflow: 'hidden' }}>
        <Img src={staticFile(HOOK.src)} style={{ position: 'absolute', height: H, left: '50%', transform: 'translateX(-50%) scale(1.2)', filter: 'blur(28px) brightness(0.45) saturate(1.2)' }} />
      </AbsoluteFill>
      <div style={{ position: 'absolute', left, top, width: cw, height: ch, borderRadius: 36, overflow: 'hidden',
        transform: `scale(${pop * drift})`, boxShadow: '0 24px 70px rgba(0,0,0,0.7)' }}>
        <Img src={staticFile(HOOK.src)} style={{ width: '100%', height: '100%' }} />
      </div>
      <HookMark cx={hx} cy={hy} rx={HOOK.rx * k} ry={HOOK.ry * k} text={HOOK.text} tx={0} ty={top - 300} textSize={96}
        arrow={arrowPath(W / 2 + 230, top - 160, W / 2 + 340, top + 20, hx + HOOK.rx * k * 0.6, hy - HOOK.ry * k * 0.9)} />
    </AbsoluteFill>
  );
};

// ---------- celebrity avatars row ----------
const AvatarRow: React.FC = () => {
  const frame = useFrame30();
  if (!AVATAR_ROW) return null;
  const len = f30(AVATAR_ROW.until - AVATAR_ROW.at);
  const n = AVATAR_ROW.files.length, size = n > 4 ? 172 : 210, gap = n > 4 ? 22 : 34;
  const total = n * size + (n - 1) * gap;
  const out = interpolate(frame, [len - 5, len], [1, 0], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  return (
    <>
      {AVATAR_ROW.files.map((file, i) => {
        const s = spring({ frame: frame - i * 3, fps: 30, config: { damping: 10, stiffness: 190, mass: 0.6 } });
        const bob = Math.sin((frame + i * 9) / 9) * 6;
        // RTL order: first avatar on the right
        const x = W / 2 + total / 2 - size - i * (size + gap);
        return (
          <div key={file} style={{ position: 'absolute', left: x, top: 0.29 * H - size / 2 + bob, width: size, height: size,
            transform: `scale(${s * out})`, borderRadius: '50%', border: '7px solid #fff',
            boxShadow: '0 12px 28px rgba(0,0,0,0.55)', overflow: 'hidden', background: '#222' }}>
            <Img src={staticFile(file)} style={{ width: '100%', height: '100%' }} />
          </div>
        );
      })}
    </>
  );
};

// ---------- star shape ----------
const Star: React.FC<{ fill: number; size: number }> = ({ fill, size }) => (
  <svg width={size} height={size} viewBox="0 0 24 24">
    <defs><linearGradient id={`s${Math.round(fill * 100)}`} x1="0" x2="1"><stop offset={fill} stopColor="#FFD400" /><stop offset={fill} stopColor="#4a4a4a" /></linearGradient></defs>
    <path d="M12 2.2l2.95 6.3 6.85.75-5.1 4.65 1.42 6.75L12 17.2l-6.12 3.45 1.42-6.75L2.2 9.25l6.85-.75z"
      fill={`url(#s${Math.round(fill * 100)})`} stroke="#fff" strokeWidth={1.1} strokeLinejoin="round" />
  </svg>
);

// ---------- rating card (score counts up, stars fill) ----------
const RatingCard: React.FC<{ r: Rating }> = ({ r }) => {
  const frame = useFrame30();
  const len = f30(r.until - r.at);
  const pop = interpolate(frame, [0, 4, 7], [0.7, 1.08, 1], { extrapolateRight: 'clamp', easing: Easing.out(Easing.quad) });
  const out = interpolate(frame, [len - 5, len], [1, 0], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const shown = Math.round(interpolate(frame, [1, 7], [0, r.score], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' }));
  const stars = interpolate(frame, [1, 9], [0, r.score / 2], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const w = 860, h = 330;
  return (
    <div style={{ position: 'absolute', left: (W - w) / 2, top: 0.27 * H - h / 2, width: w, height: h, transform: `scale(${pop * out})`,
      borderRadius: 42, background: 'linear-gradient(160deg, rgba(28,28,34,0.94), rgba(10,10,14,0.94))', border: '5px solid #FFD400',
      boxShadow: '0 20px 50px rgba(0,0,0,0.6), 0 0 40px rgba(255,212,0,0.35)', direction: 'rtl', fontFamily: 'Tajawal', fontWeight: 900 }}>
      <div style={{ position: 'absolute', right: 34, top: 30, width: 110, height: 110, borderRadius: '50%', overflow: 'hidden', border: '5px solid #fff' }}>
        <Img src={staticFile(r.avatar)} style={{ width: '100%', height: '100%' }} />
      </div>
      <div style={{ position: 'absolute', right: 164, top: 40, color: '#fff', fontSize: 52, whiteSpace: 'nowrap' }}>{r.map}</div>
      <div style={{ position: 'absolute', right: 166, top: 104, color: '#bbb', fontSize: 34 }}>التقييم</div>
      <div style={{ position: 'absolute', left: 40, top: 22, direction: 'ltr', whiteSpace: 'nowrap', textShadow: '0 6px 12px rgba(0,0,0,0.6)' }}>
        <span style={{ color: '#FFD400', fontSize: 150, lineHeight: 1 }}>{shown}</span>
        <span style={{ color: '#fff', fontSize: 70 }}>/10</span>
      </div>
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 30, display: 'flex', justifyContent: 'center', gap: 14, direction: 'ltr' }}>
        {[0, 1, 2, 3, 4].map((i) => <Star key={i} size={78} fill={Math.max(0, Math.min(1, stars - i))} />)}
      </div>
    </div>
  );
};

// ---------- final scoreboard ----------
const Scoreboard: React.FC = () => {
  const frame = useFrame30();
  const w = 900, rowH = RATINGS.length > 4 ? 136 : 150, top = (RATINGS.length > 4 ? 0.555 : 0.585) * H;
  return (
    <div style={{ position: 'absolute', left: (W - w) / 2, top, width: w, direction: 'rtl', fontFamily: 'Tajawal', fontWeight: 900 }}>
      {RATINGS.map((r, i) => {
        const s = spring({ frame: frame - i * 4, fps: 30, config: { damping: 12, stiffness: 170, mass: 0.6 } });
        return (
          <div key={r.map} style={{ height: rowH - 18, marginBottom: 18, borderRadius: 30, background: 'rgba(16,16,20,0.92)', border: '4px solid rgba(255,255,255,0.18)',
            display: 'flex', alignItems: 'center', padding: '0 26px', gap: 24, transform: `translateX(${(1 - s) * 500}px)`, opacity: s,
            boxShadow: '0 12px 30px rgba(0,0,0,0.5)' }}>
            <div style={{ width: 96, height: 96, borderRadius: '50%', overflow: 'hidden', border: '4px solid #fff', flex: 'none' }}>
              <Img src={staticFile(r.avatar)} style={{ width: '100%', height: '100%' }} />
            </div>
            <div style={{ color: '#fff', fontSize: 50, flex: 1, whiteSpace: 'nowrap', overflow: 'hidden' }}>{r.map}</div>
            <div style={{ direction: 'ltr', whiteSpace: 'nowrap' }}>
              <span style={{ color: '#FFD400', fontSize: 78 }}>{r.score}</span><span style={{ color: '#ddd', fontSize: 40 }}>/10</span>
            </div>
          </div>
        );
      })}
    </div>
  );
};

// ---------- shake / punch / flash on big hits ----------
const useImpact = (frame: number) => {
  let dx = 0, dy = 0, sc = 1, flash = 0, color = '#fff';
  for (const im of IMPACTS) {
    const t = frame - f30(im.at);
    if (t < 0 || t > 12) continue;
    if (im.shake) { const a = im.shake * Math.exp(-t / 3.5); dx += a * Math.sin(t * 2.7); dy += a * Math.cos(t * 3.3); }
    if (im.punch) sc *= 1 + (im.punch - 1) * Math.exp(-t / 3);
    if (im.flash) { const o = interpolate(t, [0, 1, 5], [0, 0.55, 0], { extrapolateRight: 'clamp' }); if (o > flash) { flash = o; color = im.flash; } }
  }
  return { dx, dy, sc, flash, color };
};

// ---------- map name banner ----------
const MapTitleCard: React.FC<{ t: MapTitle }> = ({ t }) => {
  const frame = useFrame30();
  const len = f30(t.until - t.at);
  const pop = interpolate(frame, [0, 4, 7], [0.6, 1.1, 1], { extrapolateRight: 'clamp', easing: Easing.out(Easing.quad) });
  const out = interpolate(frame, [len - 4, len], [1, 0], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const rtl = /[\u0600-\u06FF]/.test(t.text);
  return (
    <div style={{ position: 'absolute', left: 0, width: W, top: 0.24 * H, textAlign: 'center', transform: `scale(${pop * out})`, fontFamily: 'Tajawal', fontWeight: 900 }}>
      <div style={{ display: 'inline-block', padding: '10px 34px', borderRadius: 26, background: 'rgba(0,0,0,0.72)', color: '#fff', fontSize: 44, direction: 'rtl', marginBottom: 14 }}>الماب</div>
      <div style={{ color: '#FFD400', fontSize: 104, direction: rtl ? 'rtl' : 'ltr', whiteSpace: 'nowrap', WebkitTextStroke: '4px #000', paintOrder: 'stroke fill', textShadow: '0 8px 16px rgba(0,0,0,0.6)' }}>{t.text}</div>
    </div>
  );
};

// ---------- typing demo: type a word → it appears ----------
const TypeDemo: React.FC = () => {
  const frame = useFrame30();
  const per = f30((TYPE_DEMO!.until - TYPE_DEMO!.at) / TYPE_DEMO!.items.length);
  const idx = Math.min(TYPE_DEMO!.items.length - 1, Math.floor(frame / per));
  const local = frame - idx * per;
  const item = TYPE_DEMO!.items[idx];
  const typeEnd = per * 0.45;
  const chars = Math.round(interpolate(local, [2, typeEnd], [0, item.word.length], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' }));
  const appear = spring({ frame: local - typeEnd - 2, fps: 30, config: { damping: 9, stiffness: 170, mass: 0.6 } });
  const boxPop = interpolate(frame, [0, 4, 7], [0.7, 1.06, 1], { extrapolateRight: 'clamp' });
  const cursor = Math.floor(frame / 8) % 2 === 0;
  const total = f30(TYPE_DEMO!.until - TYPE_DEMO!.at);
  const out = interpolate(frame, [total - 5, total], [1, 0], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const bw = 820, bh = 150;
  return (
    <AbsoluteFill style={{ opacity: out }}>
      <div style={{ position: 'absolute', left: W / 2 - 160, top: 0.31 * H - 160, width: 320, height: 320, transform: `scale(${appear}) rotate(${(1 - appear) * -20}deg)`,
        filter: 'drop-shadow(0 14px 22px rgba(0,0,0,0.6))' }}>
        <Img src={staticFile(`icons/${item.emoji}`)} style={{ width: '100%', height: '100%' }} />
      </div>
      <div style={{ position: 'absolute', left: (W - bw) / 2, top: 0.66 * H - bh / 2, width: bw, height: bh, transform: `scale(${boxPop})`,
        borderRadius: 40, background: 'rgba(18,18,24,0.94)', border: '5px solid #8B5CF6', boxShadow: '0 18px 44px rgba(0,0,0,0.6), 0 0 34px rgba(139,92,246,0.45)',
        display: 'flex', alignItems: 'center', padding: '0 40px', gap: 24, direction: 'rtl', fontFamily: 'Tajawal', fontWeight: 900 }}>
        <div style={{ color: '#9CA3AF', fontSize: 46, whiteSpace: 'nowrap' }}>اكتب:</div>
        <div style={{ color: '#fff', fontSize: 72, whiteSpace: 'nowrap', flex: 1 }}>
          {item.word.slice(0, chars)}<span style={{ opacity: cursor ? 1 : 0, color: '#8B5CF6' }}>|</span>
        </div>
        <div style={{ width: 96, height: 96, borderRadius: 26, background: '#8B5CF6', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
          <svg width={52} height={52} viewBox="0 0 24 24"><path d="M3 12l18-8-6 18-3-8z" fill="#fff" transform="scale(-1 1) translate(-24 0)" /></svg>
        </div>
      </div>
    </AbsoluteFill>
  );
};

export const Main: React.FC = () => {
  const frame = useFrame30();
  const im = useImpact(frame);
  return (
    <AbsoluteFill style={{ background: '#000' }}>
     <AbsoluteFill style={{ transform: `translate(${im.dx}px, ${im.dy}px) scale(${im.sc * 1.035})` }}>
      <Shots />
      {CARDS.map((c, i) => (
        <Sequence key={i} from={f(c.at)} durationInFrames={Math.min(f(c.until), f(DURATION_S)) - f(c.at)} layout="none">
          <ProofCard card={c} />
        </Sequence>
      ))}
      {CARDS.filter((c) => c.mark).map((c, i) => (
        <Sequence key={`m${i}`} from={f(c.mark!.at)} durationInFrames={Math.max(1, f(c.until) - f(c.mark!.at))} layout="none">
          <CardMark card={c} mark={c.mark!} />
        </Sequence>
      ))}
      <Sequence from={0} durationInFrames={f(HOOK.until)} layout="none">
        <Opening />
      </Sequence>
      {AVATAR_ROW && (
        <Sequence from={f(AVATAR_ROW.at)} durationInFrames={f(AVATAR_ROW.until - AVATAR_ROW.at)} layout="none">
          <AvatarRow />
        </Sequence>
      )}
      {RATINGS.map((r, i) => (
        <Sequence key={`r${i}`} from={f(r.at)} durationInFrames={f(r.until) - f(r.at)} layout="none">
          <RatingCard r={r} />
        </Sequence>
      ))}
      {SCOREBOARD && (
        <Sequence from={f(SCOREBOARD.at)} durationInFrames={f(SCOREBOARD.until - SCOREBOARD.at)} layout="none">
          <Scoreboard />
        </Sequence>
      )}
      {ICONS.map((ic, i) => (
        <Sequence key={i} from={f(ic.at)} durationInFrames={f(ic.until) - f(ic.at)} layout="none">
          <IconSticker icon={ic} />
        </Sequence>
      ))}
      {MAP_TITLES.map((t, i) => (
        <Sequence key={`t${i}`} from={f(t.at)} durationInFrames={f(t.until) - f(t.at)} layout="none">
          <MapTitleCard t={t} />
        </Sequence>
      ))}
      {TYPE_DEMO && (
        <Sequence from={f(TYPE_DEMO.at)} durationInFrames={f(TYPE_DEMO.until - TYPE_DEMO.at)} layout="none">
          <TypeDemo />
        </Sequence>
      )}
      <Caption />
     </AbsoluteFill>
      <AbsoluteFill style={{ background: im.color, opacity: im.flash, pointerEvents: 'none' }} />
      {SWIPES.map((t, i) => (
        <Sequence key={`s${i}`} from={f(t)} durationInFrames={f(SWIPE_DUR + 0.2)} layout="none">
          <Swipe />
        </Sequence>
      ))}
    </AbsoluteFill>
  );
};
