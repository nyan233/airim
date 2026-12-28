import { expect, test } from '@playwright/test'

test('图片和文件传输显示真实环形进度，结束后收起', async ({ page }) => {
  await page.goto('/tests/media-progress.html')
  const rings = page.locator('[role="progressbar"]')
  await expect(rings).toHaveCount(3)
  const image = page.locator('.photo .media-ring')
  await expect(image).not.toHaveAttribute('aria-valuenow')
  await expect(image).toHaveCSS('animation-name', /turn/)
  await page.getByText('传输一半').click()
  for (const area of ['.photo', '.document', '.pending-file']) {
    const ring = page.locator(area).locator('[role="progressbar"]')
    await expect(ring).toHaveAttribute('aria-valuenow', '50')
    await expect(ring).toHaveCSS('animation-name', 'none')
    await expect(ring.locator('.arc')).toHaveCSS('stroke-dashoffset', '50px')
  }
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await expect(image.locator('.arc')).toHaveCSS('transition-duration', '0s')
  await page.getByText('结束传输').click()
  await expect(rings).toHaveCount(0)
})
