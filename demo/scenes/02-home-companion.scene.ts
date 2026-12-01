import { scene } from 'video-demo/scene';
import { enterDemoAccount, PT } from '../ui.ts';

scene(
  '02-home-companion',
  {
    title: 'Beranda Companion, Misi Harian & Jalur Belajar',
    blurb: 'Panggung Naga Biru, Target Harian, Target Skor, hingga Jalur Belajar beranimasi.',
  },
  async ({ actor, page, shot }) => {
    await enterDemoAccount(actor, page);

    // Spotlight the sunlit Blue Dragon companion stage & floating stat cards
    await actor.focus(PT.companionStage, { scale: 1.32 });
    await actor.beat(700);
    await shot('companion-stage');
    await actor.unfocus();
    await actor.beat(300);

    // Smoothly scroll down to showcase Fokus hari ini, Target Skor & Jalur Belajar
    await actor.scroll({ x: 540, y: 1000 }, 650, 900);
    await actor.beat(450);
    await shot('missions-and-targets');

    await actor.scroll({ x: 540, y: 1000 }, 850, 950);
    await actor.beat(550);
    await shot('learning-path');

    // Scroll smoothly back up to the top
    await actor.scroll({ x: 540, y: 1000 }, -1500, 900);
    await actor.beat(350);
  }
);
