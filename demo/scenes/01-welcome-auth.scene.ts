import { scene } from 'video-demo/scene';
import { PT } from '../ui.ts';

scene(
  '01-welcome-auth',
  {
    title: 'Masuk Instan & Tema Sky Companion',
    blurb: 'Layar masuk bersih beranimasi dengan maskot Naga Biru dan akses akun demo 4 bulan.',
  },
  async ({ actor, page, shot }) => {
    await actor.beat(500);
    await shot('auth-login');

    // Smoothly switch to Daftar tab and back
    await actor.click(PT.tabDaftar);
    await actor.beat(550);
    await shot('auth-register');

    await actor.click(PT.tabMasuk);
    await actor.beat(400);

    // Click Demo button smoothly and let SplashLoader reveal Beranda
    await actor.click(PT.btnDemo);
    await page.waitForTimeout(1800);
    await actor.beat(500);
    await shot('home-landed');
  }
);
