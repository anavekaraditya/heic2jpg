import { chromium } from 'playwright-core'
import fs from 'node:fs'
const out = process.argv[2]; const SLOW = 4; const LOOP = 15.6
fs.mkdirSync(out, { recursive: true })
const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH })
const ctx = await browser.newContext({ viewport: { width: 1000, height: 600 }, deviceScaleFactor: 2 })
const page = await ctx.newPage()
await page.addInitScript((slow) => { window.__stageshow = { slow } }, SLOW)
const cdp = await ctx.newCDPSession(page)
await cdp.send('Animation.enable'); await cdp.send('Animation.setPlaybackRate', { playbackRate: 1 / SLOW })
await page.goto('http://127.0.0.1:5199/?capture=dropline')
const el = page.locator('#example .ss-stage')
await el.waitFor()
const t0 = Date.now(); const list = []; let i = 0
while ((Date.now() - t0) / SLOW / 1000 < LOOP) {
  const t = (Date.now() - t0) / SLOW / 1000
  const f = `${out}/f${String(i).padStart(4, '0')}.png`
  await el.screenshot({ path: f }); list.push([f, t]); i++
  const next = t0 + i * 40 * SLOW; const w = next - Date.now(); if (w > 0) await page.waitForTimeout(w)
}
let txt = ''
for (let k = 0; k < list.length; k++) { const d = k + 1 < list.length ? list[k + 1][1] - list[k][1] : 0.04; txt += `file '${list[k][0]}'\nduration ${d.toFixed(4)}\n` }
txt += `file '${list[list.length - 1][0]}'\n`
fs.writeFileSync(`${out}/list.txt`, txt)
console.log(list.length, 'frames')
await browser.close()
