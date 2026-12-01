// Edit plan (seconds on the output timeline). Speech is pre-cut; see data/timeline.json.
export const FPS = 60;
export const DURATION_S = 26.6;

// presenter_60.mp4 = the avatar from main.mp4, pre-upscaled (12 s, 1296x2304 @ 60 fps), shared with celeb-best-maps.
export type Shot = { from: number; to: number; src: number; z0: number; z1: number; dark?: boolean; nosr?: boolean; nointerp?: boolean; video: string };
export const SHOTS: Shot[] = [
  // 0–1.05 s: hook (Opening)
  { from: 1.05, to: 3.3, src: 0.0, z0: 1.0, z1: 1.06, nosr: true, video: 'presenter_60.mp4' }, // "في هذا الماب أنت وخويك"
  { from: 3.3, to: 5.0, src: 20.0, z0: 1.06, z1: 1.12, video: 'g1.mp4' }, // "حياة One Piece" — sailing
  { from: 5.0, to: 6.3, src: 44.0, z0: 1.06, z1: 1.14, video: 'g1.mp4' }, // "كنز" — treasure room
  { from: 6.3, to: 8.0, src: 28.3, z0: 1.06, z1: 1.12, video: 'g1.mp4' }, // "تلقون جزيرة"
  { from: 8.0, to: 9.9, src: 40.0, z0: 1.06, z1: 1.12, video: 'g1.mp4' }, // "تشترون أغراض" — on the island
  { from: 9.9, to: 13.4, src: 2.0, z0: 1.04, z1: 1.14, video: 'g2.mp4' }, // "رياح وأعاصير" — fog and storm
  { from: 13.4, to: 15.6, src: 48.6, z0: 1.06, z1: 1.12, video: 'g1.mp4' }, // "تطلع لك أشياء" — hidden chest, sniper
  { from: 15.6, to: 18.46, src: 54.0, z0: 1.06, z1: 1.12, video: 'g1.mp4' }, // "تواجهكم أشياء كثيرة"
  { from: 18.46, to: 20.05, src: 24.0, z0: 1.12, z1: 1.18, dark: true, video: 'g1.mp4' }, // map card
  { from: 20.05, to: 23.4, src: 4.0, z0: 1.05, z1: 1.1, dark: true, nosr: true, video: 'presenter_60.mp4' }, // followers card
  { from: 23.4, to: 26.6, src: 8.0, z0: 1.0, z1: 1.07, nosr: true, video: 'presenter_60.mp4' }, // like & follow
];

export type Icon = { at: number; until: number; name: string; x?: number; y?: number; size?: number };
// Apple (iPhone) emojis, AI-upscaled — only where they add meaning.
export const ICONS: Icon[] = [
  { at: 3.54, until: 4.9, name: 'apple-pirate-flag.png', y: 0.3 },
  { at: 7.62, until: 8.0, name: 'apple-island.png', y: 0.3 },
  { at: 12.26, until: 13.4, name: 'apple-tornado.png', y: 0.3 },
  { at: 17.38, until: 18.4, name: 'apple-zipper-mouth.png', y: 0.3 },
  { at: 23.82, until: 24.75, name: 'apple-red-heart.png', x: -150, y: 0.3 },
  { at: 24.07, until: 24.75, name: 'custom-follow.svg', x: 150, y: 0.3 },
  { at: 24.77, until: 26.6, name: 'apple-waving-hand.png', y: 0.3 },
];

export type Mark = { at: number; x: number; y: number; rx: number; ry: number; text: string };
export type Card = { at: number; until: number; src: string; w: number; h: number; cy: number; iw: number; ih: number; scroll?: number; aspect?: number; mark?: Mark };
export const CARDS: Card[] = [
  { at: 18.46, until: 20.05, src: 'map_card.jpg', w: 860, h: 770, cy: 0.755, iw: 828, ih: 741, mark: { at: 18.68, x: 435, y: 32, rx: 265, ry: 28, text: 'اسم الماب!!' } },
  { at: 20.05, until: 23.4, src: 'followers.jpg', w: 760, h: 1000, cy: 0.56, iw: 828, ih: 1500, scroll: 1, aspect: 1500 / 828 },
];

export const AVATAR_ROW: { at: number; until: number; files: string[] } | null = null;
export type Rating = { at: number; until: number; score: number; map: string; avatar: string };
export const RATINGS: Rating[] = [];
export const SCOREBOARD: { at: number; until: number } | null = null;

// hook: the map card, red circle on the treasure chest
export const HOOK = { until: 1.05, text: 'حياة القراصنة!!', src: 'map_card.jpg', iw: 828, ih: 741, x: 460, y: 305, rx: 78, ry: 58 };

export const SWIPES: number[] = [];
export const SWIPE_DUR = 0.45;

export type Impact = { at: number; shake?: number; punch?: number; flash?: string };
export const IMPACTS: Impact[] = [
  { at: 0.0, shake: 18, punch: 1.08, flash: '#ffffff' }, // hook
  { at: 5.1, punch: 1.05, flash: '#FFD84D' }, // "كنز" — ka-ching
  { at: 12.26, shake: 14 }, // "وأعاصير"
  { at: 18.46, punch: 1.06, flash: '#ffffff' }, // map card
  { at: 20.05, punch: 1.04 }, // followers card
];

export const HIGHLIGHT = ['One', 'Piece', 'كنز', 'جزيرة', 'أغراض', 'رياح', 'وأعاصير', 'أشياء', 'أحرق', 'لايك', 'وفولو'];
