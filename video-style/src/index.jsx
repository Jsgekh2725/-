import React from 'react';
import {registerRoot, Composition} from 'remotion';
import {Explainer} from './Explainer';
import {IconSheet} from './IconSheet';
import {Trailer} from './Trailer';
import tumble from './edit-tumble.json';
import palm from './edit-palm.json';
import demo from './demo.json';
import edit from './edit.json';
import mafqood from './edit-mafqood.json';
import teatrader from './edit-teatrader.json';
import akharharf from './edit-akharharf.json';
import rank3 from './edit-rank3.json';
import dontstop from './edit-dontstop.json';
import coffee from './edit-coffee.json';
import water from './edit-water.json';
import keyitem from './edit-keyitem.json';
import slip from './edit-slip.json';

const FPS = 30;

const Root = () => (
  <>
  <Composition
    id="Explainer"
    component={Explainer}
    fps={FPS}
    width={1080}
    height={1920}
    defaultProps={demo}
    calculateMetadata={({props}) => {
      const last = props.words[props.words.length - 1];
      return {durationInFrames: Math.ceil((last.t + last.d + 0.4) * FPS)};
    }}
  />
  <Composition
    id="Scorb"
    component={Explainer}
    fps={FPS}
    width={1080}
    height={1920}
    defaultProps={edit}
    durationInFrames={Math.round(edit.duration * FPS)}
  />
  <Composition
    id="Mafqood"
    component={Explainer}
    fps={FPS}
    width={1080}
    height={1920}
    defaultProps={mafqood}
    durationInFrames={Math.round(mafqood.duration * FPS)}
  />
  <Composition
    id="TeaTrader"
    component={Explainer}
    fps={FPS}
    width={1080}
    height={1920}
    defaultProps={teatrader}
    durationInFrames={Math.round(teatrader.duration * FPS)}
  />
  <Composition
    id="AkharHarf"
    component={Explainer}
    fps={FPS}
    width={1080}
    height={1920}
    defaultProps={akharharf}
    durationInFrames={Math.round(akharharf.duration * FPS)}
  />
  <Composition
    id="Rank3"
    component={Explainer}
    fps={FPS}
    width={1080}
    height={1920}
    defaultProps={rank3}
    durationInFrames={Math.round(rank3.duration * FPS)}
  />
  <Composition
    id="DontStop"
    component={Explainer}
    fps={FPS}
    width={1080}
    height={1920}
    defaultProps={dontstop}
    durationInFrames={Math.round(dontstop.duration * FPS)}
  />
  <Composition
    id="Coffee"
    component={Explainer}
    fps={FPS}
    width={1080}
    height={1920}
    defaultProps={coffee}
    durationInFrames={Math.round(coffee.duration * FPS)}
  />
  <Composition
    id="Water"
    component={Explainer}
    fps={FPS}
    width={1080}
    height={1920}
    defaultProps={water}
    durationInFrames={Math.round(water.duration * FPS)}
  />
  <Composition
    id="KeyItem"
    component={Explainer}
    fps={FPS}
    width={1080}
    height={1920}
    defaultProps={keyitem}
    durationInFrames={Math.round(keyitem.duration * FPS)}
  />
  <Composition
    id="Slip"
    component={Explainer}
    fps={slip.fps}
    width={1080}
    height={1920}
    defaultProps={slip}
    durationInFrames={Math.round(slip.duration * slip.fps)}
  />
  <Composition
    id="Tumble"
    component={Trailer}
    fps={tumble.fps}
    width={tumble.size}
    height={tumble.size}
    defaultProps={tumble}
    durationInFrames={Math.round(tumble.duration * tumble.fps)}
  />
  <Composition
    id="Palm"
    component={Explainer}
    fps={palm.fps}
    width={1080}
    height={1920}
    defaultProps={palm}
    durationInFrames={Math.round(palm.duration * palm.fps)}
  />
  <Composition id="IconSheet" component={IconSheet} fps={30} width={3000} height={1800} durationInFrames={1} />
  </>
);

registerRoot(Root);
