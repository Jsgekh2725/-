// Edit plan (seconds on the output timeline). Speech = part 2 recording + part 1 recording, pre-cut; see data/timeline.json.
export const FPS = 60;
export const DURATION_S = 102.2;


export type Shot = { from: number; to: number; src: number; z0: number; z1: number; dark?: boolean; nosr?: boolean; nointerp?: boolean; cx?: number; video: string };
export const SHOTS: Shot[] = [
  // 0–1.05 s: hook (Opening)
  { from: 1.05, to: 4.91, src: 0.0, z0: 1.0, z1: 1.07, nosr: true, video: 'presenter_60.mp4' }, // "الجزء الثاني نروح لمشاهير روبلوكس"
  { from: 4.91, to: 10.47, src: 4.0, z0: 1.05, z1: 1.1, dark: true, nosr: true, video: 'presenter_60.mp4' }, // followers card
  { from: 10.47, to: 14.38, src: 7.0, z0: 1.04, z1: 1.1, nosr: true, video: 'presenter_60.mp4' }, // A18 intro
  { from: 14.38, to: 20.55, src: 2.0, z0: 1.06, z1: 1.12, nosr: true, video: 'presenter_60.mp4' }, // A18 profile + map name
  { from: 20.55, to: 23.0, src: 18.5, z0: 1.06, z1: 1.12, video: 'r1.mp4' }, // الدمية الواقعية
  { from: 23.0, to: 25.2, src: 44.5, z0: 1.06, z1: 1.12, video: 'r1.mp4' }, // "معصّب"
  { from: 25.2, to: 27.2, src: 68.0, z0: 1.1, z1: 1.16, video: 'r1.mp4' }, // "تصفقهم"
  { from: 27.2, to: 30.87, src: 56.0, z0: 1.06, z1: 1.12, video: 'r1.mp4' }, // 10/10
  { from: 30.87, to: 33.09, src: 0.0, z0: 1.04, z1: 1.1, nosr: true, video: 'presenter_60.mp4' }, // Badraizer intro
  { from: 33.09, to: 39.04, src: 3.0, z0: 1.06, z1: 1.12, nosr: true, video: 'presenter_60.mp4' }, // Badraizer profile + map name
  { from: 39.04, to: 42.0, src: 0.5, z0: 1.06, z1: 1.12, video: 'r4.mp4' }, // كرة القدم الممنوعة
  { from: 42.0, to: 44.8, src: 4.5, z0: 1.06, z1: 1.12, video: 'r4.mp4' },
  { from: 44.8, to: 46.41, src: 7.4, z0: 1.06, z1: 1.1, video: 'r4.mp4' }, // 8/10
  { from: 46.41, to: 49.49, src: 8.0, z0: 1.04, z1: 1.1, nosr: true, video: 'presenter_60.mp4' }, // Cedric intro
  { from: 49.49, to: 55.5, src: 1.0, z0: 1.06, z1: 1.12, nosr: true, video: 'presenter_60.mp4' }, // Cedric profile + map name
  { from: 55.5, to: 57.9, src: 8.5, z0: 1.06, z1: 1.12, video: 'r5.mp4' }, // Blade Ball
  { from: 57.9, to: 60.3, src: 11.8, z0: 1.06, z1: 1.12, video: 'r5.mp4' }, // "تعرّق" "قدرات"
  { from: 60.3, to: 63.01, src: 28.6, z0: 1.06, z1: 1.12, video: 'r5.mp4' }, // 9/10
  { from: 63.01, to: 69.3, src: 3.0, z0: 1.04, z1: 1.12, nosr: true, video: 'presenter_60.mp4' }, // Astro intro + profile
  { from: 69.3, to: 71.04, src: 9.5, z0: 1.06, z1: 1.1, nosr: true, video: 'presenter_60.mp4' }, // map name
  { from: 71.04, to: 73.4, src: 2.5, z0: 1.06, z1: 1.12, video: 'r2.mp4' }, // برج صغير لكن صعب
  { from: 73.4, to: 75.9, src: 27.0, z0: 1.06, z1: 1.12, video: 'r3.mp4' }, // "صعب" "المرحلة الأولى"
  { from: 75.9, to: 78.5, src: 7.5, z0: 1.06, z1: 1.12, video: 'r2.mp4' },
  { from: 78.5, to: 80.65, src: 34.0, z0: 1.06, z1: 1.12, video: 'r3.mp4' }, // 10/10
  { from: 80.65, to: 83.24, src: 6.0, z0: 1.04, z1: 1.1, nosr: true, video: 'presenter_60.mp4' }, // Veyron intro
  { from: 83.24, to: 88.8, src: 0.0, z0: 1.06, z1: 1.12, nosr: true, video: 'presenter_60.mp4' }, // Veyron profile + map name
  { from: 88.8, to: 90.29, src: 5.0, z0: 1.06, z1: 1.12, video: 'r7.mp4' }, // أنجو بأفكارك — runway, helicopter
  { from: 90.29, to: 91.19, src: 22.0, z0: 1.06, z1: 1.12, video: 'r6.mp4' }, // "الماب جامد" — fire on the tower
  { from: 91.19, to: 92.61, src: 34.6, z0: 1.04, z1: 1.1, cx: 200, video: 'r7.mp4' }, // "تكتب أي شي" — typing تنين
  { from: 92.61, to: 93.79, src: 40.5, z0: 1.06, z1: 1.12, video: 'r7.mp4' }, // "مهما كانت الكلمة" — تنين, Became a dragon!
  { from: 93.79, to: 95.46, src: 42.0, z0: 1.04, z1: 1.12, nointerp: true, video: 'r7.mp4' }, // the dragon flies
  { from: 95.46, to: 96.57, src: 57.0, z0: 1.06, z1: 1.12, video: 'r7.mp4' }, // 10/10 — dragon on the runway, fire
  { from: 96.57, to: 102.2, src: 5.0, z0: 1.05, z1: 1.1, dark: true, nosr: true, video: 'presenter_60.mp4' }, // scoreboard + outro
];

export type Icon = { at: number; until: number; name: string; x?: number; y?: number; size?: number };
// Apple (iPhone) emojis, AI-upscaled — only where they add meaning.
export const ICONS: Icon[] = [
  { at: 23.61, until: 24.9, name: 'apple-angry.png', y: 0.3 },
  { at: 40.27, until: 41.6, name: 'apple-soccer.png', y: 0.3 },
  { at: 58.39, until: 59.55, name: 'apple-hot-face.png', y: 0.3 },
  { at: 74.97, until: 76.2, name: 'apple-skull.png', y: 0.3 },
  { at: 98.23, until: 99.4, name: 'apple-red-heart.png', x: -150, y: 0.25 },
  { at: 98.47, until: 99.4, name: 'custom-follow.svg', x: 150, y: 0.25 },
  { at: 101.06, until: 102.2, name: 'apple-waving-hand.png', y: 0.25 },
];

export type Mark = { at: number; x: number; y: number; rx: number; ry: number; text: string };
export type Card = { at: number; until: number; src: string; w: number; h: number; cy: number; iw: number; ih: number; scroll?: number; aspect?: number; mark?: Mark };
export const CARDS: Card[] = [
  { at: 4.91, until: 10.25, src: 'followers.jpg', w: 760, h: 1000, cy: 0.56, iw: 828, ih: 1696, scroll: 1, aspect: 1696 / 828 },
  { at: 13.19, until: 18.05, src: 'profile_a18.jpg', w: 860, h: 775, cy: 0.72, iw: 828, ih: 746 },
  { at: 32.14, until: 37.3, src: 'profile_badraizer.jpg', w: 860, h: 707, cy: 0.72, iw: 828, ih: 681 },
  { at: 49.49, until: 54.4, src: 'profile_cedric.jpg', w: 860, h: 814, cy: 0.72, iw: 828, ih: 784 },
  { at: 64.39, until: 69.2, src: 'profile_astro.jpg', w: 860, h: 730, cy: 0.72, iw: 828, ih: 703 },
  { at: 83.24, until: 87.2, src: 'profile_veyron.jpg', w: 860, h: 787, cy: 0.72, iw: 828, ih: 758 },
  // map pages (top of the Roblox game page, AI-upscaled) when the map name is said
  { at: 18.99, until: 21.4, src: 'map_a18.jpg', w: 860, h: 744, cy: 0.72, iw: 828, ih: 716 },
  { at: 37.35, until: 39.9, src: 'map_badraizer.jpg', w: 860, h: 744, cy: 0.72, iw: 828, ih: 716 },
  { at: 54.52, until: 56.6, src: 'map_cedric.jpg', w: 860, h: 744, cy: 0.72, iw: 828, ih: 716 },
  { at: 69.31, until: 71.9, src: 'map_astro.jpg', w: 860, h: 744, cy: 0.72, iw: 828, ih: 716 },
  { at: 87.3, until: 89.8, src: 'map_veyron.jpg', w: 860, h: 744, cy: 0.72, iw: 828, ih: 716 },
];

// map name banner when it is said ("وقال جرب ماب ...")
export type MapTitle = { at: number; until: number; text: string };
export const MAP_TITLES: MapTitle[] = [
  { at: 18.99, until: 20.55, text: 'دمية واقعية للغاية' },
  { at: 37.35, until: 39.04, text: 'كرة القدم الممنوعة' },
  { at: 54.52, until: 55.5, text: 'كرة شفرة' },
  { at: 69.31, until: 71.04, text: 'برج صغير ولكن صعب' },
  { at: 87.3, until: 88.8, text: 'أنجو بأفكارك' },
];

// typing demo — not used any more (the map's gameplay recording arrived)
export const TYPE_DEMO: { at: number; until: number; items: { word: string; emoji: string }[] } | null = null;

export const AVATAR_ROW: { at: number; until: number; files: string[] } | null =
  { at: 2.19, until: 4.91, files: ['avatar_a18.png', 'avatar_badraizer.png', 'avatar_cedric.png', 'avatar_astro.png', 'avatar_veyron.png'] };

export type Rating = { at: number; until: number; score: number; map: string; avatar: string };
export const RATINGS: Rating[] = [
  { at: 29.76, until: 30.87, score: 10, map: 'دمية واقعية للغاية', avatar: 'avatar_a18.png' },
  { at: 45.67, until: 46.41, score: 8, map: 'كرة القدم الممنوعة', avatar: 'avatar_badraizer.png' },
  { at: 62.03, until: 63.01, score: 9, map: 'كرة شفرة', avatar: 'avatar_cedric.png' },
  { at: 79.6, until: 80.65, score: 10, map: 'برج صغير ولكن صعب', avatar: 'avatar_astro.png' },
  { at: 95.46, until: 96.57, score: 10, map: 'أنجو بأفكارك', avatar: 'avatar_veyron.png' },
];
export const SCOREBOARD: { at: number; until: number } | null = { at: 96.57, until: 102.2 };

// hook: A18 profile, red circle on the follower count
export const HOOK = { until: 1.05, text: 'الجزء الثاني!!', src: 'profile_a18.jpg', iw: 828, ih: 746, x: 605, y: 268, rx: 92, ry: 50 };

export const SWIPES: number[] = [10.2, 20.13, 38.85, 55.07, 70.67, 88.37];
export const SWIPE_DUR = 0.45;

export type Impact = { at: number; shake?: number; punch?: number; flash?: string };
export const IMPACTS: Impact[] = [
  { at: 0.0, shake: 18, punch: 1.08, flash: '#ffffff' }, // hook
  { at: 13.19, shake: 12, punch: 1.05 }, // A18 reveal
  { at: 26.86, shake: 22, punch: 1.07, flash: '#ffffff' }, // "تصفقهم" — slap
  { at: 29.76, punch: 1.05, flash: '#FFD84D' }, // 10/10
  { at: 32.14, shake: 12, punch: 1.05 }, // Badraizer reveal
  { at: 45.67, punch: 1.05, flash: '#FFD84D' }, // 8/10
  { at: 49.49, shake: 12, punch: 1.05 }, // Cedric reveal
  { at: 62.03, punch: 1.05, flash: '#FFD84D' }, // 9/10
  { at: 64.39, shake: 12, punch: 1.05 }, // Astro reveal
  { at: 74.97, shake: 14 }, // "ما قدرت أتعدى المرحلة الأولى"
  { at: 79.6, punch: 1.05, flash: '#FFD84D' }, // 10/10
  { at: 83.24, shake: 12, punch: 1.05 }, // Veyron reveal
  { at: 93.79, shake: 20, punch: 1.07, flash: '#ffffff' }, // the dragon appears
  { at: 95.46, punch: 1.05, flash: '#FFD84D' }, // 10/10
  { at: 96.57, punch: 1.04 }, // scoreboard
];

export const HIGHLIGHT = ['لمشاهير', 'A18', 'الدمية', 'الواقعية', 'تاريخي', 'معصّب', 'تصفقهم', 'بدرايزر', 'الممنوعة', 'عشوائية', 'سيدريك', 'Blade', 'Ball', 'تعرّق', 'قدرات', 'أسترو', 'برج', 'صعب', 'فايرون', 'أنجو', 'بأفكارك', 'الكلمة', 'تكتب', 'يصير', 'لايك', 'وفولو', 'اللايك', 'والفولو', '10K', '10', '8', '9'];
