// Renders store/src/promo.html frame by frame and encodes an MP4.
// node render.js <out.mp4> [fps] [--stills t1,t2,...]
const { spawn } = require('child_process');
const path = require('path');
const puppeteer = require('puppeteer-core');
const ffmpeg = require('ffmpeg-static');

const out = process.argv[2];
const fps = Number(process.argv[3] || 30);
const stillsArg = process.argv.indexOf('--stills');
const stills = stillsArg > 0 ? process.argv[stillsArg + 1].split(',').map(Number) : null;
const PAGE = 'file:///D:/dsa/dse_sim_app/store/src/promo.html';

(async () => {
  const browser = await puppeteer.launch({
    executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe',
    headless: true,
    args: ['--allow-file-access-from-files', '--hide-scrollbars'],
  });
  const page = await browser.newPage();
  await page.setViewport({ width: 1920, height: 1080, deviceScaleFactor: 1 });
  await page.goto(PAGE, { waitUntil: 'load' });
  await page.evaluate(() => window.ready);
  const duration = await page.evaluate(() => window.DURATION);

  if (stills) {
    for (const t of stills) {
      await page.evaluate((x) => window.render(x), t);
      await page.screenshot({ path: path.join(path.dirname(out), `still_${t}.png`) });
    }
    await browser.close();
    return;
  }

  const frames = Math.round(duration * fps);
  const ff = spawn(ffmpeg, [
    '-y', '-f', 'image2pipe', '-framerate', String(fps), '-i', '-',
    // silent stereo track: some players and YouTube handle files with audio better
    '-f', 'lavfi', '-i', 'anullsrc=channel_layout=stereo:sample_rate=48000',
    '-shortest', '-c:v', 'libx264', '-preset', 'slow', '-crf', '18', '-pix_fmt', 'yuv420p',
    '-c:a', 'aac', '-b:a', '128k', '-movflags', '+faststart', out,
  ], { stdio: ['pipe', 'inherit', 'pipe'] });
  let err = '';
  ff.stderr.on('data', (d) => { err += d; });

  for (let i = 0; i < frames; i++) {
    await page.evaluate((x) => window.render(x), i / fps);
    const buf = await page.screenshot({ type: 'png' });
    if (!ff.stdin.write(buf)) await new Promise((r) => ff.stdin.once('drain', r));
    if (i % 90 === 0) process.stdout.write(`frame ${i}/${frames}\n`);
  }
  ff.stdin.end();
  const code = await new Promise((r) => ff.on('close', r));
  await browser.close();
  if (code !== 0) { console.error(err.slice(-2000)); process.exit(1); }
  console.log(`done: ${frames} frames, ${duration.toFixed(1)}s -> ${out}`);
})().catch((e) => { console.error(e); process.exit(1); });
