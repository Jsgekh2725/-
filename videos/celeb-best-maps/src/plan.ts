// Edit plan (seconds on the output timeline). Speech = speech1 + speech2, pre-cut; see data/timeline.json.
export const FPS = 60;
export const DURATION_S = 89.7;

// Presenter = the avatar from main.mp4, pre-upscaled once to public/presenter_60.mp4 (12 s loop, 1296x2304 @ 60 fps).


// nosr: no per-shot AI upscale (presenter is pre-upscaled; dark shots sit behind cards).
export type Shot = { from: number; to: number; src: number; z0: number; z1: number; dark?: boolean; nosr?: boolean; nointerp?: boolean; video: string };
export const SHOTS: Shot[] = [
  // 0–1.05 s: hook (Opening)
  { from: 1.05, to: 6.1, src: 0.0, z0: 1.0, z1: 1.08, nosr: true, video: 'presenter_60.mp4' }, // "قررت أروح لمشاهير روبلوكس"
  { from: 6.1, to: 12.0, src: 5.5, z0: 1.05, z1: 1.1, dark: true, nosr: true, video: 'presenter_60.mp4' }, // followers card
  { from: 12.0, to: 16.87, src: 2.0, z0: 1.05, z1: 1.12, nosr: true, video: 'presenter_60.mp4' }, // MSH intro
  { from: 16.87, to: 22.0, src: 12.0, z0: 1.12, z1: 1.18, dark: true, video: 'r1.mp4' }, // MSH chat
  { from: 22.0, to: 24.2, src: 1.0, z0: 1.08, z1: 1.14, video: 'r1.mp4' }, // تاجر التمور — market
  { from: 24.2, to: 26.3, src: 0.3, z0: 1.08, z1: 1.14, video: 'r2.mp4' }, // date sorting table
  { from: 26.3, to: 28.4, src: 6.3, z0: 1.08, z1: 1.14, video: 'r1.mp4' }, // "مطور سعودي"
  { from: 28.4, to: 30.2, src: 7.6, z0: 1.08, z1: 1.14, video: 'r2.mp4' }, // pickup truck
  { from: 30.2, to: 32.0, src: 33.0, z0: 1.08, z1: 1.14, video: 'r1.mp4' }, // 9/10
  { from: 32.0, to: 35.94, src: 5.0, z0: 1.05, z1: 1.12, nosr: true, video: 'presenter_60.mp4' }, // Ranio intro
  { from: 35.94, to: 40.9, src: 30.0, z0: 1.12, z1: 1.18, dark: true, video: 'r6.mp4' }, // Ranio chat
  { from: 40.9, to: 42.9, src: 19.0, z0: 1.08, z1: 1.14, video: 'r7.mp4' }, // Teddy — corridor
  { from: 42.9, to: 44.9, src: 14.0, z0: 1.08, z1: 1.14, video: 'r6.mp4' },
  { from: 44.9, to: 46.6, src: 16.0, z0: 1.1, z1: 1.18, video: 'r6.mp4' }, // "ومرعب"
  { from: 46.6, to: 48.9, src: 27.0, z0: 1.08, z1: 1.14, video: 'r6.mp4' }, // 8/10
  { from: 48.9, to: 52.99, src: 7.0, z0: 1.05, z1: 1.12, nosr: true, video: 'presenter_60.mp4' }, // Ray intro
  { from: 52.99, to: 58.6, src: 8.0, z0: 1.12, z1: 1.18, dark: true, video: 'r3.mp4' }, // Ray chat
  { from: 58.6, to: 60.4, src: 1.5, z0: 1.08, z1: 1.14, video: 'r3.mp4' }, // Time Bomb
  { from: 60.4, to: 62.3, src: 16.6, z0: 1.08, z1: 1.16, video: 'r4.mp4' }, // explosion
  { from: 62.3, to: 64.9, src: 13.5, z0: 1.08, z1: 1.14, video: 'r3.mp4' }, // 10/10
  { from: 64.9, to: 68.61, src: 1.0, z0: 1.05, z1: 1.12, nosr: true, video: 'presenter_60.mp4' }, // Hltita intro
  { from: 68.61, to: 74.3, src: 0.2, z0: 1.12, z1: 1.18, dark: true, video: 'r5.mp4' }, // Hltita chat
  { from: 74.3, to: 76.4, src: 15.3, z0: 1.08, z1: 1.14, video: 'r5.mp4' }, // lizard map
  { from: 76.4, to: 79.0, src: 2.0, z0: 1.05, z1: 1.1, video: 'r5.mp4' }, // "صعب" — upgrades menu
  { from: 79.0, to: 81.3, src: 17.0, z0: 1.08, z1: 1.14, video: 'r5.mp4' },
  { from: 81.3, to: 83.2, src: 18.5, z0: 1.08, z1: 1.14, video: 'r5.mp4' }, // oud player
  { from: 83.2, to: 84.9, src: 19.8, z0: 1.08, z1: 1.14, video: 'r5.mp4' }, // 10/10
  { from: 84.9, to: 89.7, src: 7.0, z0: 1.05, z1: 1.12, dark: true, nosr: true, video: 'presenter_60.mp4' }, // outro scoreboard
];

export type Icon = { at: number; until: number; name: string; x?: number; y?: number; size?: number };
// Few icons — only where they add meaning.
export const ICONS: Icon[] = [
  { at: 27.66, until: 28.75, name: 'custom-saudi.svg', y: 0.3, size: 240 },
  { at: 45.01, until: 46.4, name: 'face-screaming-in-fear.svg', y: 0.3 },
  { at: 76.86, until: 78.0, name: 'hot-face.svg', y: 0.3 },
  { at: 86.92, until: 88.2, name: 'red-heart.svg', x: -150, y: 0.27 },
  { at: 87.28, until: 88.2, name: 'custom-follow.svg', x: 150, y: 0.27 },
  { at: 88.25, until: 89.7, name: 'waving-hand.svg', y: 0.27 },
];

// mark = red circle + text on the card at a given time (x/y/rx/ry in source image px)
export type Mark = { at: number; x: number; y: number; rx: number; ry: number; text: string };
export type Card = { at: number; until: number; src: string; w: number; h: number; cy: number; iw: number; ih: number; scroll?: number; aspect?: number; mark?: Mark };
export const CARDS: Card[] = [
  { at: 6.24, until: 12.0, src: 'followers.jpg', w: 760, h: 1000, cy: 0.56, iw: 828, ih: 1503, scroll: 1, aspect: 1503 / 828 },
  { at: 14.33, until: 16.87, src: 'profile_msh.jpg', w: 900, h: 741, cy: 0.71, iw: 828, ih: 682 },
  { at: 16.87, until: 21.85, src: 'chat_msh.jpg', w: 940, h: 559, cy: 0.71, iw: 828, ih: 492, mark: { at: 20.74, x: 217, y: 175, rx: 70, ry: 30, text: 'تاجر التمور!!' } },
  { at: 33.97, until: 35.94, src: 'profile_ranio.jpg', w: 900, h: 822, cy: 0.7, iw: 828, ih: 756 },
  { at: 35.94, until: 40.7, src: 'chat_ranio.jpg', w: 760, h: 1037, cy: 0.64, iw: 828, ih: 1130, mark: { at: 39.81, x: 400, y: 765, rx: 72, ry: 34, text: 'Teddy!!' } },
  { at: 50.92, until: 52.99, src: 'profile_ray.jpg', w: 900, h: 712, cy: 0.71, iw: 828, ih: 655 },
  { at: 52.99, until: 58.4, src: 'chat_ray.jpg', w: 940, h: 740, cy: 0.69, iw: 828, ih: 652, mark: { at: 56.42, x: 752, y: 412, rx: 70, ry: 30, text: 'Time Bomb!!' } },
  { at: 67.02, until: 68.61, src: 'profile_hltita.jpg', w: 900, h: 621, cy: 0.72, iw: 828, ih: 571 },
  { at: 68.61, until: 73.95, src: 'chat_hltita.jpg', w: 800, h: 919, cy: 0.66, iw: 828, ih: 951, mark: { at: 72.04, x: 598, y: 514, rx: 125, ry: 32, text: 'ألقِ الطعام للضبان!!' } },
];

// celebrity avatars row on "لمشاهير روبلوكس"
export const AVATAR_ROW = { at: 1.77, until: 5.9, files: ['avatar_msh.png', 'avatar_ranio.png', 'avatar_ray.png', 'avatar_hltita.png'] };

// rating reveal after each review
export type Rating = { at: number; until: number; score: number; map: string; avatar: string };
export const RATINGS: Rating[] = [
  { at: 30.93, until: 32.0, score: 9, map: 'تاجر التمور', avatar: 'avatar_msh.png' },
  { at: 47.69, until: 48.9, score: 8, map: 'Teddy', avatar: 'avatar_ranio.png' },
  { at: 63.86, until: 64.9, score: 10, map: 'Time Bomb', avatar: 'avatar_ray.png' },
  { at: 83.84, until: 84.9, score: 10, map: 'ألقِ الطعام للضبان', avatar: 'avatar_hltita.png' },
];
export const SCOREBOARD = { at: 84.93, until: 89.7 };

// hook: MSH profile card, red circle on the follower count
export const HOOK = { until: 1.05, text: 'سألت المشاهير!!', src: 'profile_msh.jpg', iw: 828, ih: 682, x: 610, y: 285, rx: 90, ry: 52 };

// "ويلا نبدأ" + every "ويلا نجربه" → swipe into the gameplay
export const SWIPES = [11.75, 21.82, 40.69, 58.34, 73.91];
export const SWIPE_DUR = 0.45;

// Visual hits synced with the big sound effects: shake (px), punch (zoom), flash colour.
export type Impact = { at: number; shake?: number; punch?: number; flash?: string };
export const IMPACTS: Impact[] = [
  { at: 0.0, shake: 18, punch: 1.08, flash: '#ffffff' }, // hook
  { at: 14.33, shake: 12, punch: 1.05 }, // MSH reveal
  { at: 30.93, punch: 1.05, flash: '#FFD84D' }, // 9/10
  { at: 33.97, shake: 12, punch: 1.05 }, // Ranio reveal
  { at: 45.01, shake: 16, flash: '#ff1a1a' }, // "ومرعب"
  { at: 47.69, punch: 1.05, flash: '#FFD84D' }, // 8/10
  { at: 50.92, shake: 12, punch: 1.05 }, // Ray reveal
  { at: 61.5, shake: 24, punch: 1.08, flash: '#FFB040' }, // bomb explosion
  { at: 63.86, punch: 1.06, flash: '#FFD84D' }, // 10/10
  { at: 67.02, shake: 12, punch: 1.05 }, // Hltita reveal
  { at: 83.84, punch: 1.06, flash: '#FFD84D' }, // 10/10
  { at: 84.93, punch: 1.04 }, // scoreboard
];

// caption words drawn in yellow
export const HIGHLIGHT = ['لمشاهير', 'أفضل', 'لايك', 'وفولو', 'MSH', 'التمور', 'سعودي', 'رانيو', 'Teddy', 'ومرعب', 'راي', 'Bomb', 'MM2', 'حلتيته', 'للضبان', 'صعب', 'وأصعب', '9', '8', '10'];
