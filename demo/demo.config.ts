import { expect } from '@playwright/test';
import { defineDemo } from 'video-demo/define';

export default defineDemo({
  name: 'strive',
  build: {
    command:
      'C:\\Users\\USER\\Documents\\Digisafe-APK\\flutter\\bin\\flutter.bat build web --release --no-wasm-dry-run --no-tree-shake-icons',
    output: 'build/web',
    forbid: [],
  },
  stage: { width: 1080, height: 1920 },
  clock: {
    anchor: '2026-12-01T09:00:00.000Z',
    timezone: 'Asia/Jakarta',
    locale: 'id-ID',
  },
  themes: ['light'],
  storage: () => ({}),
  entries: {
    app: {
      path: '/',
      ready: async (page) => {
        await page.waitForSelector(
          'flutter-view, flt-glass-pane, flt-semantics-placeholder',
          {
            state: 'attached',
            timeout: 25000,
          }
        );
        // Allow Flutter Web CanvasKit + initial 950ms SplashLoader animation to settle
        await page.waitForTimeout(2600);
      },
    },
  },
  mock: (page, ctx) => import('./mock.ts').then((made) => made.mock(page, ctx)),
  tour: [
    '01-welcome-auth',
    '02-home-companion',
    '03-focus-pomodoro',
    '04-micro-drill',
    '05-prodi-recommender',
    '06-analytics-log-wrapped',
  ],
});
