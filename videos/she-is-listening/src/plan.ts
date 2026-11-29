// Edit plan (seconds on the output timeline). Speech is pre-cut; see data/timeline.json.
export const FPS = 60;
export const DURATION_S = 22.4;

// map card image (map_card.jpg, 828x739): where to circle for the hook and for the name callback (source px)
export const MAP = {
  src: 'map_card.jpg', w: 828, h: 739, bgX: 50,
  hook: { x: 450, y: 300, rx: 175, ry: 210 }, // the grinning mother in the artwork
  name: { x: 332, y: 32, rx: 175, ry: 46 }, // map title
};

// nointerp: fast camera motion → no motion interpolation (frames are repeated to 60 fps instead)
export type Shot = { from: number; to: number; src: number; z0: number; z1: number; dark?: boolean; nointerp?: boolean; video: string };
// g1 = hallway / stairs / mother, g2 = bedroom, father jump scare, living room, kitchen
export const SHOTS: Shot[] = [
  // 0–3.95 s: map-card opening (Opening in Main.tsx)
  { from: 3.95, to: 5.2, src: 1.1, z0: 1.08, z1: 1.14, video: 'g1.mp4' }, // "وتحاولون تجمعون" — sneaking with the flashlight
  { from: 5.2, to: 7.25, src: 24.0, z0: 1.06, z1: 1.14, video: 'g2.mp4' }, // "أكل للسهرة بالمطبخ" — popcorn, milk
  { from: 7.25, to: 9.75, src: 2.4, z0: 1.04, z1: 1.2, video: 'g1.mp4' }, // "لا تصحّون أمك وأبوك" — slow push up the stairs
  { from: 9.75, to: 10.85, src: 21.05, z0: 1.1, z1: 1.26, nointerp: true, video: 'g1.mp4' }, // "هذا اللي يصير" — the mother comes down the stairs at you
  { from: 10.85, to: 12.0, src: 13.3, z0: 1.08, z1: 1.14, video: 'g2.mp4' }, // "والماب فيه أشياء كثيرة" — your friend sneaking in the dark
  { from: 12.0, to: 13.1, src: 4.0, z0: 1.08, z1: 1.14, video: 'g2.mp4' }, // "ما ودي أحرق عليكم" — bedroom
  { from: 13.1, to: 15.15, src: 17.0, z0: 1.15, z1: 1.2, dark: true, video: 'g2.mp4' }, // map card
  { from: 15.15, to: 19.05, src: 19.5, z0: 1.15, z1: 1.2, dark: true, video: 'g2.mp4' }, // followers card
  { from: 19.05, to: 20.95, src: 21.0, z0: 1.08, z1: 1.14, video: 'g2.mp4' }, // like & follow
  { from: 20.95, to: 22.4, src: 23.1, z0: 1.1, z1: 1.16, nointerp: true, video: 'g1.mp4' }, // mother in the hallway — end callback
];

export type Icon = { at: number; until: number; name: string; x?: number; y?: number; size?: number };
// y = centre as fraction of height; x = offset from centre in px. Few icons, only where they add meaning.
export const ICONS: Icon[] = [
  { at: 7.59, until: 8.7, name: 'shushing-face.svg', y: 0.3 },
  { at: 12.4, until: 13.1, name: 'zipper-mouth-face.svg', y: 0.3 },
  { at: 19.35, until: 20.3, name: 'red-heart.svg', x: -150, y: 0.3 },
  { at: 19.57, until: 20.3, name: 'custom-follow.svg', x: 150, y: 0.3 },
  { at: 20.31, until: 20.95, name: 'waving-hand.svg', y: 0.3 },
];

export type Card = { at: number; until: number; src: string; w: number; h: number; cy: number; scroll?: number; aspect?: number };
export const CARDS: Card[] = [
  { at: 13.1, until: 15.15, src: 'map_card.jpg', w: 820, h: 732, cy: 0.72 },
  { at: 15.2, until: 19.05, src: 'followers.jpg', w: 760, h: 1000, cy: 0.55, scroll: 1, aspect: 1528 / 828 },
];

export const HOOK = { until: 1.0, text: 'لا تصحّونها!!' };
export const OPENING_END = 3.95; // map card + hook, then cut to gameplay
export const CALLBACK = { at: 13.45, text: 'اسم الماب!!' };
export const SWIPE = { at: 14.95, dur: 0.45 }; // map name → followers
// red circle on the mother at the very end (loops back to the hook)
export const END_HOOK: { at: number; cx: number; cy: number; rx: number; ry: number; ty: number; text: string } | null =
  { at: 21.5, cx: 380, cy: 900, rx: 170, ry: 230, ty: 420, text: 'لا تصحّونها!!' };

// Visual hits synced with the big sound effects: shake (px), punch (zoom), flash colour.
export type Impact = { at: number; shake?: number; punch?: number; flash?: string };
export const IMPACTS: Impact[] = [
  { at: 0.0, shake: 18, punch: 1.08, flash: '#ffffff' }, // hook
  { at: 7.59, punch: 1.03 }, // 🤫
  { at: 10.15, shake: 26, punch: 1.1, flash: '#ff1a1a' }, // jump scare
  { at: 11.0, shake: 8 }, // mother appears
  { at: 13.1, punch: 1.06, flash: '#ffffff' }, // map card
  { at: 15.2, punch: 1.04 }, // followers card
  { at: 19.57, punch: 1.04 }, // follow
  { at: 21.5, shake: 14, flash: '#ff1a1a' }, // end callback on the mother
];

// caption words drawn in yellow
export const HIGHLIGHT = ['تسهرون', 'أكل', 'تصحّون', 'يصير', 'أحرق', 'لايك', 'وفولو'];
