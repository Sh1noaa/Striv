import { scene } from 'video-demo/scene';
import { enterDemoAccount, PT } from '../ui.ts';

scene(
  '06-analytics-log-wrapped',
  {
    title: 'Grafik Analitik, Catat Skor, Silabus & Rapor Wrapped',
    blurb: 'Pantau tren TryOut, Samapta, silabus materi, hingga kartu Rapor Wrapped siap bagikan.',
  },
  async ({ actor, page, shot }) => {
    await enterDemoAccount(actor, page);

    // Tab 2: Grafik Analitik
    await actor.click(PT.navGrafik);
    await page.waitForTimeout(450);
    await shot('tab-grafik');
    await actor.scroll({ x: 540, y: 1000 }, 520, 800);
    await actor.beat(450);

    // Tab 3: Catat TryOut & Samapta
    await actor.click(PT.navCatat);
    await page.waitForTimeout(450);
    await shot('tab-catat');

    // Tab 4: Materi & Silabus
    await actor.click(PT.navMateri);
    await page.waitForTimeout(450);
    await shot('tab-materi');

    // Tab 5: Profil & Rapor Wrapped
    await actor.click(PT.navProfil);
    await page.waitForTimeout(500);
    await shot('tab-profil');

    await actor.click(PT.profileShareRow);
    await page.waitForTimeout(500);
    await actor.click(PT.shareTabWrapped);
    await actor.beat(550);
    await shot('rapor-wrapped');
  }
);
