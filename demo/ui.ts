import type { Actor } from 'video-demo/actor';
import type { Page } from '@playwright/test';

/**
 * Coordinates on our deterministic 1080x1920 Portrait Full HD stage
 * (405x720 logical Flutter canvas scaled 2.667x edge-to-edge).
 */
export const PT = {
  // AuthScreen
  tabMasuk: { x: 340, y: 785 },
  tabDaftar: { x: 740, y: 785 },
  btnDemo: { x: 540, y: 1796 },

  // Top HUD
  topShop: { x: 840, y: 118 },
  topProfile: { x: 965, y: 118 },

  // Beranda (JourneyTab) - exact measured positions on 1080x1920
  companionStage: { x: 540, y: 800 },
  statDaily: { x: 300, y: 1130 },
  statStreak: { x: 780, y: 1130 },
  btnStartFocus: { x: 540, y: 1385 },
  btnMicroDrill: { x: 300, y: 1640 },
  btnCekProdi: { x: 780, y: 1640 },

  // Bottom Navigation Bar (5 tabs)
  navJalur: { x: 110, y: 1835 },
  navGrafik: { x: 324, y: 1835 },
  navCatat: { x: 540, y: 1835 },
  navMateri: { x: 756, y: 1835 },
  navProfil: { x: 970, y: 1835 },

  // Session Modal (1080x1920 bottom sheet)
  sessionTrackSkd: { x: 560, y: 895 },
  sessionTrackUtbk: { x: 205, y: 895 },
  sessionStartBtn: { x: 540, y: 1765 },

  // Micro-Drill Modal (measured from 04-micro-drill-drill-kecermatan.png)
  drillTabPauli: { x: 240, y: 850 },
  drillTabKecermatan: { x: 540, y: 850 },
  drillTabHitung: { x: 840, y: 850 },
  drillStartBtn: { x: 540, y: 1745 },

  // Prodi Recommender Modal
  recoTabPtn: { x: 315, y: 415 },
  recoTabKed: { x: 765, y: 415 },
  recoBucketSafe: { x: 225, y: 800 },
  recoBucketClose: { x: 540, y: 800 },
  recoBucketDream: { x: 855, y: 800 },
  recoClose: { x: 970, y: 270 },

  // Profile Tab -> Share Card Modal (measured from 06-analytics-log-wrapped-rapor-wrapped.png)
  profileShareRow: { x: 540, y: 1620 },
  shareTabWrapped: { x: 755, y: 545 },
} as const;

/**
 * Signs into the rich 4-month Demo account from AuthScreen with smooth motion
 * and waits for the animated SplashLoader transition to settle on Beranda.
 */
export async function enterDemoAccount(
  actor: Actor,
  page: Page
): Promise<void> {
  await actor.click(PT.btnDemo);
  // Wait for 800ms SplashLoader + 340ms AnimatedSwitcher to reveal JourneyTab
  await page.waitForTimeout(1600);
  await actor.beat(250);
}
