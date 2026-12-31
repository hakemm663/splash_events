// Records an intro that a website draws with CSS animations, as PNG frames.
// Every frame is set to its exact time, so nothing is dropped. Needs Node 22+
// and Chrome, no packages:
//   node tool/record_web_intro.mjs <url> <css selector> <seconds> <out folder> [css to add]
//   swift tool/encode_video.swift <out folder> intro.mp4
import { spawn } from 'node:child_process';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const [url, selector, seconds, out, css = ''] = process.argv.slice(2);
const chrome =
  process.env.CHROME ??
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const fps = 30;
const size = { width: 430, height: 932, deviceScaleFactor: 2, mobile: true };

mkdirSync(out, { recursive: true });
// A profile of its own: the one of the user is never opened.
const profile = mkdtempSync(join(tmpdir(), 'record-intro-'));
const browser = spawn(chrome, [
  '--headless=new', '--remote-debugging-port=0', '--no-first-run',
  '--hide-scrollbars', `--user-data-dir=${profile}`, 'about:blank',
]);
try {
  const root = await new Promise((resolve, reject) => {
    let text = '';
    browser.stderr.on('data', (d) => {
      text += d;
      const m = text.match(/ws:\/\/([^/]+)\//);
      if (m) resolve(m[1]);
    });
    setTimeout(() => reject(new Error('Chrome did not start')), 15000).unref();
  });
  const pages = await (await fetch(`http://${root}/json`)).json();
  const socket = new WebSocket(
    pages.find((p) => p.type === 'page').webSocketDebuggerUrl,
  );
  await new Promise((r) => (socket.onopen = r));
  let id = 0;
  const waiting = new Map();
  socket.onmessage = ({ data }) => {
    const m = JSON.parse(data);
    waiting.get(m.id)?.(m);
  };
  const send = (method, params = {}) =>
    new Promise((resolve, reject) => {
      waiting.set(++id, (m) =>
        m.error ? reject(new Error(m.error.message)) : resolve(m.result),
      );
      socket.send(JSON.stringify({ id, method, params }));
    });
  const run = async (expression) => {
    const r = await send('Runtime.evaluate', {
      expression, awaitPromise: true, returnByValue: true,
    });
    if (r.exceptionDetails) {
      throw new Error(r.exceptionDetails.exception?.description);
    }
    return r.result.value;
  };

  await send('Page.enable');
  await send('Emulation.setDeviceMetricsOverride', size);
  // Stops the intro at its first moment, and keeps the page from removing it.
  await send('Page.addScriptToEvaluateOnNewDocument', {
    source: `
      const css = ${JSON.stringify(css)};
      window.__intro = new Promise((done) => {
        const look = () => {
          const el = document.querySelector(${JSON.stringify(selector)});
          if (!el) return requestAnimationFrame(look);
          const s = document.createElement('style');
          s.textContent = '*{animation-play-state:paused!important}' + css;
          document.head.append(s);
          el.remove = () => {};
          el.classList.add = () => {}; // often the class that fades it out
          done(el);
        };
        look();
      });`,
  });
  await send('Page.navigate', { url });
  await new Promise((r) => setTimeout(r, 2500));
  const count = await run(`(async () => {
    const el = await window.__intro;
    await document.fonts.ready;
    window.__films = el.getAnimations({ subtree: true });
    window.__films.forEach((a) => a.pause());
    return window.__films.length;
  })()`);
  console.log(`${count} animations`);
  for (let i = 0; i < seconds * fps; i++) {
    await run(`window.__films.forEach((a) => (a.currentTime = ${(i * 1000) / fps}));
      new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)))`);
    const { data } = await send('Page.captureScreenshot', { format: 'png' });
    writeFileSync(
      join(out, `${String(i).padStart(4, '0')}.png`),
      Buffer.from(data, 'base64'),
    );
  }
  socket.close();
  console.log('ok');
} finally {
  browser.kill();
  await new Promise((r) => browser.on('exit', r));
  rmSync(profile, { recursive: true, force: true, maxRetries: 5 });
}
