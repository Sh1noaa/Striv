import { scene } from 'video-demo/scene';
import { enterDemoAccount, PT } from '../ui.ts';

scene(
  '03-focus-pomodoro',
  {
    title: 'Sesi Fokus & Siklus Pomodoro Otomatis',
    blurb: 'Pilih subtes UTBK atau SKD, atur durasi & istirahat otomatis, lalu mulai timer bercahaya.',
  },
  async ({ actor, page, shot }) => {
    await enterDemoAccount(actor, page);

    // Tap Mulai sesi fokus
    await actor.click(PT.btnStartFocus);
    await page.waitForTimeout(550);
    await shot('session-setup');

    // Switch track pill to show fluid chip animation
    await actor.click(PT.sessionTrackSkd);
    await actor.beat(350);
    await actor.click(PT.sessionTrackUtbk);
    await actor.beat(350);

    // Scroll gently to bottom of SessionModal and start glowing timer
    await actor.scroll({ x: 540, y: 1200 }, 380, 650);
    await actor.beat(250);
    await actor.click(PT.sessionStartBtn);
    await page.waitForTimeout(550);
    await actor.focus({ x: 540, y: 920 }, { scale: 1.38 });
    await actor.beat(1800);
    await shot('timer-running');
    await actor.unfocus();
    await actor.beat(350);
  }
);
