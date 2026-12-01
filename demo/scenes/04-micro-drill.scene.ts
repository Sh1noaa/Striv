import { scene } from 'video-demo/scene';
import { enterDemoAccount, PT } from '../ui.ts';

scene(
  '04-micro-drill',
  {
    title: 'Micro-Drill 60 Detik: Pauli, Kecermatan & Hitung Cepat',
    blurb: 'Latihan refleks ala Duolingo untuk pejuang PTN dan Sekolah Kedinasan.',
  },
  async ({ actor, page, shot }) => {
    await enterDemoAccount(actor, page);

    // Open Micro-Drill 60d from Beranda
    await actor.click(PT.btnMicroDrill);
    await page.waitForTimeout(500);
    await shot('drill-pauli');

    // Switch through all 3 modes cleanly
    await actor.click(PT.drillTabKecermatan);
    await actor.beat(450);
    await shot('drill-kecermatan');

    await actor.click(PT.drillTabHitung);
    await actor.beat(450);

    // Start live 60s Sprint Hitung Cepat
    await actor.click(PT.drillStartBtn);
    await page.waitForTimeout(450);
    await shot('drill-live');

    // Tap two answers smoothly
    await actor.click({ x: 310, y: 1200 });
    await actor.beat(350);
    await actor.click({ x: 770, y: 1200 });
    await actor.beat(450);
  }
);
