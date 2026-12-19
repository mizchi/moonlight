import { defineConfig } from '@playwright/test';
import base from './playwright.config';

export default defineConfig(base, {
  testDir: './eval',
  testMatch: '**/*.veriss.ts',
  outputDir: 'tmp/veriss-results',
  reporter: [['list'], ['html', { outputFolder: 'tmp/veriss', open: 'never' }]],
  use: { screenshot: 'only-on-failure' },
});
