// Accessibility-driven playtest for the Whiskword web build.
// Usage: node tool/playtest/bot.js <url> <shotDir>
// Drives the game only through screen-reader labels (role + aria-label).
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const url = process.argv[2] || 'http://localhost:8765/';
const shots = process.argv[3] || 'shots';
fs.mkdirSync(shots, { recursive: true });
const words = JSON.parse(fs.readFileSync(path.join(__dirname, '../../assets/data/pantry_words.json'))).words;

const results = [];
function check(name, ok, detail = '') {
  results.push({ name, ok });
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${detail ? '  (' + detail + ')' : ''}`);
}

async function labels(page) {
  return page.$$eval('flt-semantics, flt-semantics-img', (es) =>
    es.map((e) => ({
      role: e.getAttribute('role'),
      label: (e.getAttribute('aria-label') || e.textContent || '').trim(),
      checked: e.getAttribute('aria-checked'),
      disabled: e.getAttribute('aria-disabled'),
    })).filter((x) => x.label));
}
const byLabel = (page, text, role) =>
  page.locator(`flt-semantics${role ? `[role="${role}"]` : ''}`).filter({ hasText: text }).or(
    page.locator(`flt-semantics${role ? `[role="${role}"]` : ''}[aria-label="${text}"]`)).first();
async function has(page, re) {
  return (await labels(page)).some((l) => re.test(l.label));
}
async function find(page, re) {
  return (await labels(page)).find((l) => re.test(l.label));
}
async function waitFor(page, re, ms = 8000) {
  const end = Date.now() + ms;
  while (Date.now() < end) {
    if (await has(page, re)) return true;
    await page.waitForTimeout(150);
  }
  return false;
}
async function tap(page, text, role = 'button') {
  await byLabel(page, text, role).click();
  await page.waitForTimeout(120);
}
async function score(page) {
  const l = await find(page, /^Score \d+$/);
  return l ? Number(l.label.split(' ')[1]) : -1;
}
async function heat(page) {
  const l = await find(page, /^Pot heat \d+ percent$/);
  return l ? Number(l.label.split(' ')[2]) : -1;
}

// Reads the tiles and shelf clue, finds the pantry word, taps it in order.
async function solveOne(page) {
  const ls = await labels(page);
  const tiles = ls.filter((l) => /^Letter [A-Z]$/.test(l.label) && l.disabled !== 'true').map((l) => l.label.slice(-1));
  const shelf = (ls.find((l) => /^Shelf: /.test(l.label)) || { label: '' }).label.replace(/^Shelf: /, '').split(', ')[0];
  const key = [...tiles].sort().join('');
  const hit = words.find((w) => w.shelf === shelf && [...w.word].sort().join('') === key);
  if (!hit) return null;
  for (let i = 0; i < hit.word.length; i++) {
    // Pick the n-th enabled tile with that letter (tiles fade once used).
    await page.locator(`flt-semantics[role="button"]:not([aria-disabled="true"])`).filter({ hasText: new RegExp(`^Letter ${hit.word[i]}$`) })
      .or(page.locator(`flt-semantics[role="button"][aria-label="Letter ${hit.word[i]}"]:not([aria-disabled="true"])`)).first().click();
    await page.waitForTimeout(90);
  }
  return hit.word;
}

(async () => {
  const browser = await chromium.launch();
  const ctx = await browser.newContext({ viewport: { width: 540, height: 960 }, deviceScaleFactor: 2 });
  const page = await ctx.newPage();
  const errors = [];
  page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });
  page.on('pageerror', (e) => errors.push(String(e)));

  await page.goto(url);
  await waitFor(page, /^Start$/, 20000);
  await page.waitForTimeout(800);

  // 1. Home screen.
  const home = await labels(page);
  check('home shows Start', home.some((l) => l.label === 'Start'));
  check('home shows Music switch', home.some((l) => l.label === 'Music' && l.role === 'switch'));
  check('home shows Sound switch', home.some((l) => l.label === 'Sound' && l.role === 'switch'));
  check('home shows Best score: 0', home.some((l) => l.label === 'Best score: 0'));
  await page.screenshot({ path: `${shots}/01_home.png` });

  // 2. Switches persist across a reload.
  await tap(page, 'Music', 'switch');
  await tap(page, 'Sound', 'switch');
  let sw = await labels(page);
  check('switches turn off', sw.find((l) => l.label === 'Music').checked === 'false' && sw.find((l) => l.label === 'Sound').checked === 'false');
  await page.reload();
  await waitFor(page, /^Start$/, 20000);
  sw = await labels(page);
  check('switches stay off after reload', sw.find((l) => l.label === 'Music').checked === 'false' && sw.find((l) => l.label === 'Sound').checked === 'false');
  await tap(page, 'Music', 'switch');
  await tap(page, 'Sound', 'switch');
  sw = await labels(page);
  check('switches turn back on', sw.find((l) => l.label === 'Music').checked === 'true' && sw.find((l) => l.label === 'Sound').checked === 'true');

  // 3. Start shows the hint and Score 0.
  await tap(page, 'Start');
  await waitFor(page, /^Score 0$/);
  check('play screen shows Score 0', await has(page, /^Score 0$/));
  check('how-to-play hint shows before first move', await has(page, /Tap the letters in order/));
  check('letter tiles are labelled', await has(page, /^Letter [A-Z]$/));
  check('Pause button is labelled', await has(page, /^Pause$/));
  await page.waitForTimeout(400);
  await page.screenshot({ path: `${shots}/02_ready.png` });

  // 4. Play for real.
  let solved = 0;
  for (let i = 0; i < 6; i++) {
    const w = await solveOne(page);
    if (w) solved++;
    await page.waitForTimeout(250);
  }
  const midScore = await score(page);
  check('solving words raises the score', solved >= 5 && midScore > 0, `${solved} words, score ${midScore}`);
  check('hint disappears after the first move', !(await has(page, /Tap the letters in order/)));
  // Leave one letter placed so the board shows progress mid-word.
  await page.locator('flt-semantics[role="button"]').filter({ hasText: /^Letter [A-Z]$/ }).or(page.locator('flt-semantics[role="button"][aria-label^="Letter "]')).first().click();
  await page.waitForTimeout(300);
  await page.screenshot({ path: `${shots}/03_play.png` });

  // 5. Pause freezes everything.
  const h1 = await heat(page);
  const s1 = await score(page);
  await tap(page, 'Pause');
  check('pause panel opens', await waitFor(page, /^Resume$/, 3000));
  const shotA = await page.screenshot();
  await page.waitForTimeout(3000);
  const shotB = await page.screenshot();
  check('tiles are blocked while paused', !(await has(page, /^Letter [A-Z]$/)));
  await tap(page, 'Resume');
  check('resume closes the panel', !(await has(page, /^Resume$/)));
  const h2 = await heat(page);
  check('nothing moves while paused', shotA.equals(shotB) && h2 - h1 <= 2 && s1 === (await score(page)), `3 s paused: frames identical, heat ${h1}% -> ${h2}% incl. click latency`);
  await page.waitForTimeout(1500);
  check('pot heats again after resume', (await heat(page)) > h2, `heat ${h2}->${await heat(page)}`);

  // 6. Stop playing and let the pot boil over.
  const over = await waitFor(page, /^Final score \d+$/, 120000);
  check('game-over panel appears', over);
  const fin = Number((await find(page, /^Final score \d+$/)).label.split(' ')[2]);
  check('new best line shows', await has(page, /^New best score!$/));
  const stored = await page.evaluate(() => localStorage.getItem('whisk.best_score'));
  check('saved best equals final score', Number(stored) === fin, `stored ${stored}, final ${fin}`);
  check('Play again and Main menu buttons', (await has(page, /^Play again$/)) && (await has(page, /^Main menu$/)));
  await page.waitForTimeout(400);
  await page.screenshot({ path: `${shots}/04_game_over.png` });

  // 7. Play again restarts at 0; Main menu shows the record, which survives reload.
  await tap(page, 'Play again');
  check('play again starts at Score 0', await waitFor(page, /^Score 0$/, 3000));
  check('hint shows again on a new run', await has(page, /Tap the letters in order/));
  await tap(page, 'Pause');
  await tap(page, 'Main menu');
  check('main menu shows the new best', await waitFor(page, new RegExp(`^Best score: ${fin}$`), 4000));
  await page.reload();
  check('best score survives reload', await waitFor(page, new RegExp(`^Best score: ${fin}$`), 20000));

  check('no console errors', errors.length === 0, errors.join(' | '));
  const passed = results.filter((r) => r.ok).length;
  console.log(`\n${passed}/${results.length} checks passed`);
  await browser.close();
  process.exit(passed === results.length ? 0 : 1);
})();
