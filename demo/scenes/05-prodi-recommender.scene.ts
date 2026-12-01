import { scene } from 'video-demo/scene';
import { enterDemoAccount, PT } from '../ui.ts';

scene(
  '05-prodi-recommender',
  {
    title: 'Rekomendasi Prodi Otomatis (9.179 Prodi & 119 Kedinasan)',
    blurb: 'Simulasi peluang UTBK dan SKD di 177 kampus dan 119 sekolah kedinasan se-Indonesia.',
  },
  async ({ actor, page, shot }) => {
    await enterDemoAccount(actor, page);

    // Open Cek Prodi Aman from Beranda
    await actor.click(PT.btnCekProdi);
    await page.waitForTimeout(700);
    await shot('reco-ptn-safe');

    // Switch between Hampir Tembus & Target Impian
    await actor.click(PT.recoBucketClose);
    await actor.beat(450);
    await shot('reco-ptn-close');

    // Switch to Sekolah Kedinasan (SKD)
    await actor.click(PT.recoTabKed);
    await actor.beat(450);
    await actor.click(PT.recoBucketSafe);
    await actor.beat(500);
    await shot('reco-kedinasan');

    // Smooth scroll through matched institutions
    await actor.scroll({ x: 540, y: 1400 }, 420, 750);
    await actor.beat(400);
  }
);
