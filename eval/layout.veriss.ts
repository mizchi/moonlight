import { expect, test, type Page } from '@playwright/test';
import type { LayoutSummary } from 'veriss';
import { analyzeHTML } from 'veriss/html';
import { analyzePage, snapshotPage } from 'veriss-playwright';

const viewports = [
  { width: 320, height: 568 },
  { width: 375, height: 700 },
  { width: 768, height: 900 },
  { width: 1280, height: 800 },
];

const examples = {
  embed: '#editor svg',
  'api-demo': '#editor-container svg',
  free_draw: '#canvas',
  preview: '#preview2 .preview-overlay',
  webcomponent: '#editor2 .preview-container',
};

// A page can be unknown and still contain a concrete layout violation.
async function report(scope: string, result: LayoutSummary) {
  const codes = new Set(result.diagnostics.map(d => d.code));
  console.log('veriss', test.info().titlePath.slice(-2).join(' '), scope, result.status, ...codes);
  await test.info().attach(`${scope}.json`, {
    body: JSON.stringify(result, null, 2),
    contentType: 'application/json',
  });
  const errors = result.diagnostics.filter(d => d.code.startsWith('E_LAYOUT_'));
  expect.soft(errors.map(d => d.message), `veriss ${scope}`).toEqual([]);
}

async function checkPage(page: Page) {
  const { width, height } = page.viewportSize()!;
  await page.evaluate(async () => { await document.fonts.ready; });
  await report('page', await analyzePage(page, {
    viewport: { min: width, max: width, height: { min: height, max: height } },
    integrity: true,
  }));
  const overflow = await page.evaluate(() => {
    const root = document.documentElement;
    return root.scrollWidth - root.clientWidth;
  });
  if (overflow > 0) {
    // The overflowing content can be below the fold, e.g. the Web Component snippet.
    await test.info().attach('full-page.png', {
      body: await page.screenshot({ fullPage: true }),
      contentType: 'image/png',
    });
  }
  expect.soft(overflow, 'Chromium: document horizontal overflow (px)').toBe(0);
}

async function checkPalette(page: Page) {
  // Analyse each flex row independently of the fixed toolbar and the SVG canvas.
  const inputs = page.locator('input[type=color]');
  await expect(inputs).toHaveCount(2);
  for (const input of await inputs.all()) {
    await expect.soft(input).toBeInViewport({ ratio: 1 });
  }
  const rows = await inputs.evaluateAll(inputs => inputs.map(input => {
    const row = input.parentElement!.parentElement!;
    const label = row.querySelector('span')!;
    const range = document.createRange();
    range.selectNodeContents(label);
    const copy = row.cloneNode(true) as HTMLElement;
    const controls = copy.querySelectorAll<HTMLElement>('button,input');
    row.querySelectorAll('button,input').forEach((control, i) => {
      const style = getComputedStyle(control);
      controls[i].style.minWidth = style.minWidth;
      controls[i].style.boxSizing = style.boxSizing;
    });
    return {
      name: label.textContent!.trim(), html: copy.outerHTML,
      textWidth: Math.ceil(range.getBoundingClientRect().width),
      width: row.clientWidth, height: row.clientHeight, scrollWidth: row.scrollWidth,
    };
  }));
  for (const { name, html, textWidth, width, height, scrollWidth } of rows) {
    await report(name, analyzeHTML(html, {
      name, css: '',
      viewport: { min: width, max: width, height: { min: height, max: height } },
      boxes: { span: { minInlineSize: textWidth, maxInlineSize: textWidth } },
    }));
    expect.soft(scrollWidth, `Chromium: ${name} row width (px)`).toBeLessThanOrEqual(width);
  }
}

for (const viewport of viewports) {
  test.describe(`${viewport.width}x${viewport.height}`, () => {
    test.use({ viewport });

    test('editor', async ({ page }) => {
      await page.goto('/');
      await expect(page.locator('svg [data-id]').first()).toBeVisible();
      await checkPage(page);
      await page.getByRole('button', { name: 'Rectangle' }).click();
      await page.mouse.move(0, 0);
      const toggle = page.getByRole('button', { name: '☰' });
      if (await toggle.isVisible()) await toggle.click();
      await checkPalette(page);
      const hit = await page.getByRole('button', { name: 'Canvas', exact: true }).evaluate(el => {
        const r = el.getBoundingClientRect();
        return el.contains(document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2));
      });
      expect.soft(hit, 'Chromium: Canvas button center receives clicks').toBe(true);
    });

    for (const [name, ready] of Object.entries(examples)) {
      test(name, async ({ page }) => {
        await page.goto(`/examples/${name}.html`);
        await expect(page.locator(ready).first()).toBeVisible();
        await checkPage(page);
        if (name === 'free_draw') {
          const drawable = await page.locator('#canvas').evaluate(svg =>
            svg.contains(document.elementFromPoint(innerWidth / 2, innerHeight - 40)));
          expect.soft(drawable, 'The bottom of the canvas accepts drawing input').toBe(true);
        }
        if (name === 'preview') {
          for (const card of await page.locator('.preview-item').all()) {
            const overflow = await card.evaluate(el => el.scrollWidth - el.clientWidth);
            expect.soft(overflow, 'Preview must fit its card').toBe(0);
          }
          await page.locator('#preview2').click();
          const close = page.getByRole('button', { name: 'Close' });
          await expect(close).toBeVisible();
          const overflow = await close.evaluate(button => {
            const dialog = button.parentElement!.parentElement!;
            return dialog.scrollWidth - dialog.clientWidth;
          });
          expect.soft(overflow, 'Preview dialog horizontal overflow (px)').toBe(0);
        }
        if (name === 'embed') {
          // Check the host's width contract separately from the editor it mounts.
          const { css } = await snapshotPage(page);
          const host = await page.locator('.editor-container').evaluate(el => {
            const shell = el.cloneNode(true) as HTMLElement;
            shell.querySelector('#editor')!.replaceChildren();
            return { html: shell.outerHTML, width: el.clientWidth };
          });
          await report('embed-host', analyzeHTML(host.html, {
            css, viewport: { min: viewport.width, max: viewport.width },
            hostInset: viewport.width - host.width,
          }));
        }
      });
    }
  });
}
