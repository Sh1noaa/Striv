import type { Page } from '@playwright/test';
import type { MockContext } from 'video-demo/define';

export async function mock(_page: Page, _ctx: MockContext): Promise<unknown> {
  // Strive runs 100% offline using local assets (9,179 prodi & 119 kedinasan)
  // and SharedPreferences/localStorage, so no network mocks are required.
  return {};
}
