import React, {useEffect, useState} from 'react';
import {
  AbsoluteFill,
  Audio,
  OffthreadVideo,
  Sequence,
  continueRender,
  delayRender,
  interpolate,
  random,
  spring,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from 'remotion';
import '@fontsource/luckiest-guy/latin-400.css';

// Beat-synced square trailer: shots cut on the song's kicks, a punch-zoom on every kick, a title logo on
// the drop, a black flash, and a black smoke wipe at the end. Everything is timed in seconds from props.

const LOGO_FONT = 'Luckiest Guy';
const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'};

const stroke = (px, color) =>
  Array.from({length: 24}, (_, a) => {
    const r = (a / 24) * Math.PI * 2;
    return `${(Math.cos(r) * px).toFixed(1)}px ${(Math.sin(r) * px).toFixed(1)}px 0 ${color}`;
  }).join(',');

const useFont = () => {
  const [handle] = useState(() => delayRender('logo font'));
  useEffect(() => {
    document.fonts.load(`100px "${LOGO_FONT}"`, 'TUMBLE DASH').then(() => continueRender(handle));
  }, [handle]);
};

// Seconds since the most recent kick (Infinity before the first).
const sinceKick = (t, kicks) => {
  const k = kicks.filter((x) => x <= t).pop();
  return k == null ? Infinity : t - k;
};

const Logo = ({t, logo, kicks, size}) => {
  const {fps} = useVideoConfig();
  if (t < logo.t || t > logo.end) return null;
  const age = (t - logo.t) * fps;
  const pop = spring({frame: age, fps, config: {damping: 9, stiffness: 160, mass: 0.7}});
  const outP = interpolate(t, [logo.end - 0.35, logo.end], [0, 1], clamp);
  const kick = sinceKick(t, kicks);
  const bump = kick < 0.2 ? interpolate(kick, [0, 0.2], [0.08, 0]) : 0;
  const scale = pop * (1 + bump) * (1 + outP * 0.35);
  const wobble = Math.sin(age / 7) * 2;
  const word = (text, fill, edge, fontSize, extra = {}) => (
    <div
      style={{
        fontFamily: LOGO_FONT,
        fontSize,
        lineHeight: 0.92,
        color: fill,
        letterSpacing: 2,
        textShadow: `${stroke(fontSize * 0.07, edge)}, 0 ${fontSize * 0.12}px 0 ${edge}, 0 ${fontSize * 0.16}px 30px #000a`,
        ...extra,
      }}
    >
      {text}
    </div>
  );
  return (
    <AbsoluteFill
      style={{
        alignItems: 'center',
        justifyContent: 'center',
        opacity: 1 - outP,
        filter: `blur(${outP * 14}px)`,
      }}
    >
      <div
        style={{
          display: 'flex',
          flexDirection: 'column',
          alignItems: 'center',
          transform: `scale(${scale}) rotate(${-5 + wobble}deg)`,
          marginTop: -size * 0.04,
        }}
      >
        {word('TUMBLE', '#ffffff', '#3a1470', size * 0.2, {marginBottom: size * 0.01})}
        {word('DASH', '#9d3cff', '#24074f', size * 0.24, {
          filter: `drop-shadow(0 ${-size * 0.004}px 0 #e3b8ff)`,
        })}
      </div>
    </AbsoluteFill>
  );
};

const Smoke = ({t, smoke, size}) => {
  if (t < smoke.t) return null;
  const p = interpolate(t, [smoke.t, smoke.end - 0.25], [0, 1], clamp);
  return (
    <AbsoluteFill>
      {Array.from({length: 22}).map((_, i) => {
        const delay = random(`sd${i}`) * 0.55;
        const g = interpolate(p, [delay, Math.min(1, delay + 0.45)], [0, 1], clamp);
        const r = g * size * (0.18 + random(`sr${i}`) * 0.22);
        const x = random(`sx${i}`) * size;
        const y = random(`sy${i}`) * size;
        return (
          <div
            key={i}
            style={{
              position: 'absolute',
              left: x - r,
              top: y - r,
              width: r * 2,
              height: r * 2,
              borderRadius: '50%',
              background: 'radial-gradient(circle, #000 0%, #000 62%, #0000 72%)',
            }}
          />
        );
      })}
      <AbsoluteFill style={{background: '#000', opacity: interpolate(p, [0.75, 1], [0, 1], clamp)}} />
    </AbsoluteFill>
  );
};

export const Trailer = ({shots, kicks, logo, flash, smoke, song, size}) => {
  useFont();
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const t = frame / fps;
  const kick = sinceKick(t, kicks);
  const punch = kick < 0.22 ? interpolate(kick, [0, 0.22], [0.045, 0], clamp) : 0;
  const lift = kick < 0.12 ? interpolate(kick, [0, 0.12], [0.18, 0], clamp) : 0;
  return (
    <AbsoluteFill style={{background: '#000'}}>
      <AbsoluteFill style={{transform: `scale(${1 + punch})`, filter: `brightness(${1 + lift}) saturate(1.12)`}}>
        {shots.map((s, i) => (
          <Sequence key={i} from={Math.round(s.at * fps)} durationInFrames={Math.round(s.dur * fps)}>
            <OffthreadVideo src={staticFile(s.file)} muted style={{width: '100%', height: '100%', objectFit: 'cover'}} />
          </Sequence>
        ))}
      </AbsoluteFill>
      <AbsoluteFill style={{background: 'radial-gradient(ellipse at 50% 50%, transparent 55%, #0008 100%)'}} />
      <Logo t={t} logo={logo} kicks={kicks} size={size} />
      {t >= flash.t && t < flash.end ? <AbsoluteFill style={{background: '#000'}} /> : null}
      <Smoke t={t} smoke={smoke} size={size} />
      <Audio src={staticFile(song)} />
    </AbsoluteFill>
  );
};
