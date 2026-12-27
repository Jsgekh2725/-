import {useCurrentFrame, useVideoConfig} from 'remotion';

// Animation clock in 30 fps units, so hand-tuned frame counts (pop in 4 frames, live 30 frames...) look the
// same at any output frame rate. Use the real useCurrentFrame/useVideoConfig for Sequence, startFrom and
// durationInFrames, which must stay in real frames.
export const useT = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  return {f: (frame * 30) / fps, fps: 30};
};
