import { chromium } from 'playwright-core'
import fs from 'node:fs'
const [url, out, secs] = process.argv.slice(2)
fs.rmSync(out, { recursive: true, force: true }); fs.mkdirSync(out, { recursive: true })
const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH })
const page = await browser.newPage({ viewport: { width: 1600, height: 1200 }, deviceScaleFactor: 1 })
await page.goto(url)
await page.addStyleTag({ content: 'html{zoom:2}' }); await page.waitForSelector('.plate svg')
await page.evaluate(() => document.querySelector('.plate').scrollIntoView({block: 'start'})); await page.waitForTimeout(800)
const box = await page.locator('.plate').boundingBox()
const cdp = await page.context().newCDPSession(page)
const frames = []; const reads = []
cdp.on('Page.screencastFrame', async (f) => {
  frames.push([f.metadata.timestamp, f.data]); cdp.send('Page.screencastFrameAck', { sessionId: f.sessionId }).catch(() => {})
})
await page.evaluate(() => document.getElementById('play').click())
await cdp.send('Page.startScreencast', { format: 'png', everyNthFrame: 1, maxWidth: 1600, maxHeight: 1200 })
const t0 = Date.now()
while (Date.now() - t0 < secs * 1000) { reads.push([(Date.now() - t0) / 1000, await page.textContent('#read')]); await page.waitForTimeout(250) }
await cdp.send('Page.stopScreencast')
let txt = ''
frames.forEach(([t, d], i) => { const f = `${out}/f${String(i).padStart(4, '0')}.png`; fs.writeFileSync(f, Buffer.from(d, 'base64')); const n = frames[i + 1]; txt += `file '${f}'\nduration ${(n ? n[0] - t : 0.04).toFixed(4)}\n` })
txt += `file '${out}/f${String(frames.length - 1).padStart(4, '0')}.png'\n`
fs.writeFileSync(`${out}/list.txt`, txt)
console.log(frames.length, 'frames; plate', JSON.stringify(box))
let last = ''; for (const [t, r] of reads) if (r !== last) { console.log(t.toFixed(2), r); last = r }
await browser.close()
