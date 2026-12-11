const assert = require('node:assert/strict');
const {createServer} = require('node:http');
const {createReadStream} = require('node:fs');
const {readFile, stat} = require('node:fs/promises');
const {resolve, extname, sep} = require('node:path');
const {after, before, test} = require('node:test');
const {chromium} = require('playwright-core');

const web = resolve(__dirname, '../../build/web');
let server;
let browser;
let origin;

before(async () => {
  await stat(resolve(web, 'index.html'));
  const types = {
    '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json',
    '.wasm': 'application/wasm', '.css': 'text/css', '.ttf': 'font/ttf',
  };
  server = createServer(async (request, response) => {
    const path = decodeURIComponent(new URL(request.url, 'http://localhost').pathname);
    const file = resolve(web, '.' + (path === '/' ? '/index.html' : path));
    const info = file.startsWith(web + sep) && await stat(file).catch(() => null);
    if (!info?.isFile()) {
      response.writeHead(404).end();
      return;
    }
    response.setHeader('Content-Type', types[extname(file)] || 'application/octet-stream');
    createReadStream(file).pipe(response);
  });
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  origin = 'http://127.0.0.1:' + server.address().port;
  browser = await chromium.launch({channel: 'chrome'});
});

after(async () => {
  await browser?.close();
  server?.close();
});

const button = (page, name) => page.getByRole('button', {name, exact: true});
const total = (page, amount) => page.getByRole('heading', {name: amount});
const file = body => ({
  name: 'cash-balancer-backup.json', mimeType: 'application/json',
  buffer: Buffer.from(body),
});

async function withApp(t, run) {
  const page = await browser.newPage({acceptDownloads: true, locale: 'en-US'});
  t.after(() => page.close());
  page.setDefaultTimeout(15000);
  const exceptions = [];
  page.on('pageerror', error => exceptions.push(error.message));
  await page.goto(origin);
  await page.locator('flt-semantics-placeholder').evaluate(element => element.click());
  await button(page, 'Load sample portfolio').waitFor();
  try {
    await run(page);
  } catch (error) {
    t.diagnostic(await page.locator('body').ariaSnapshot().catch(() => 'Page unavailable'));
    throw error;
  }
  assert.deepEqual(exceptions, []);
}

async function settings(page) {
  await button(page, 'Settings').click();
  await page.getByRole('heading', {name: 'Settings', exact: true}).waitFor();
}

async function download(page) {
  const [result] = await Promise.all([
    page.waitForEvent('download'), button(page, 'Export all portfolios').click(),
  ]);
  return readFile(await result.path(), 'utf8');
}

async function selectBackup(page, json) {
  await button(page, 'Restore backup').click();
  const [picker] = await Promise.all([
    page.waitForEvent('filechooser'), button(page, 'Choose JSON file').click(),
  ]);
  await picker.setFiles(file(json));
}

async function recordDeletionMessages(page) {
  await page.evaluate(() => {
    const watched = /Page not found|Couldn't save the change/;
    window.deleteMessages = [];
    new MutationObserver(records => {
      for (const record of records) {
        const nodes = record.type === 'characterData'
          ? [record.target] : [...record.addedNodes, ...record.removedNodes];
        for (const node of nodes) {
          if (watched.test(node.textContent)) window.deleteMessages.push(node.textContent);
        }
      }
    }).observe(document.body, {subtree: true, childList: true, characterData: true});
  });
}

for (const wallet of [false, true]) {
  test(`delete and Undo ${wallet ? 'a wallet' : 'an asset'}`, t => withApp(t, async page => {
    await button(page, 'Load sample portfolio').click();
    await total(page, /10,460/).waitFor();
    const editor = wallet ? 'Edit a Wallet' : 'Edit an Asset';
    // The first wallet and the first asset both belong to Stocks.
    if (wallet) {
      await page.getByRole('button', {name: /^Edit a Wallet STOCKS/}).click();
    } else {
      await page.getByRole('button', {name: /^S&P 500 ETF/}).click();
    }
    await page.getByRole('heading', {name: editor}).waitFor();
    await recordDeletionMessages(page);
    await button(page, 'Delete').click();
    if (wallet) await page.getByRole('alertdialog').getByRole('button', {name: 'Delete'}).click();
    await total(page, wallet ? /4,500/ : /6,260/).waitFor();
    await button(page, 'Undo').click();
    await total(page, /10,460/).waitFor();
    await button(page, 'Undo').waitFor({state: 'hidden'});
    assert.deepEqual(await page.evaluate(() => window.deleteMessages), []);
  }));
}

test('paste a grouped price and get a named confirmation when moving the asset', t => withApp(t, async page => {
  await button(page, 'Load sample portfolio').click();
  await total(page, /10,460/).waitFor();
  await button(page, 'Update price').first().click();
  await page.getByRole('textbox', {name: 'Unit price'}).fill('5,000.00');
  await button(page, 'Save').click();
  await total(page, /11,260/).waitFor();

  await page.getByRole('button', {name: /^S&P 500 ETF/}).click();
  await page.getByRole('textbox', {name: 'Unit price'}).fill('5100');
  await button(page, 'Move').click();
  await button(page, 'Back').click();
  assert.equal(await page.getByRole('textbox', {name: 'Unit price'}).inputValue(), '5100');
  await button(page, 'Move').click();
  await page.getByRole('heading', {name: 'Move "S&P 500 ETF"'}).waitFor();
  assert.equal(await button(page, 'Save').isDisabled(), true);
  await page.getByRole('button', {name: /^CRYPTO/}).click();
  await button(page, 'Save').click();
  await page.getByText('Moved S&P 500 ETF to Crypto', {exact: true}).first().waitFor();
  await total(page, /11,360/).waitFor();

  await settings(page);
  const wallets = JSON.parse(await download(page)).portfolios[0].wallets;
  const moved = wallets.find(wallet => wallet.name === 'Crypto').items
    .find(item => item.name === 'S&P 500 ETF');
  assert.equal(moved.price, 5100);
  assert.equal(wallets.find(wallet => wallet.name === 'Stocks').items
    .some(item => item.name === 'S&P 500 ETF'), false);
}));

test('backup preview keeps the edited price and malformed files keep the portfolio intact', t => withApp(t, async page => {
  await button(page, 'Load sample portfolio').click();
  await total(page, /10,460/).waitFor();
  await settings(page);
  const backup = await download(page);
  await button(page, 'Back').click();
  await total(page, /10,460/).waitFor();
  await button(page, 'Update price').first().click();
  await page.getByRole('textbox', {name: 'Unit price'}).fill('5000');
  await button(page, 'Save').click();
  await total(page, /11,260/).waitFor();
  await settings(page);
  await selectBackup(page, backup);
  await page.getByText(/Merge adds 0 records and keeps 9 existing records/).waitFor({state: 'attached'});
  await button(page, 'Merge').click();
  await page.getByText('Backup restored').first().waitFor({state: 'attached'});
  const merged = JSON.parse(await download(page));
  const stocks = merged.portfolios[0].wallets.find(wallet => wallet.name === 'Stocks');
  assert.equal(stocks.items.find(item => item.name === 'S&P 500 ETF').price, 5000);
  assert.equal(merged.portfolios[0].wallets.length, 3);
  await selectBackup(page, '{broken');
  await page.getByText(/valid Cash Balancer backup/).first().waitFor({state: 'attached'});
  assert.deepEqual(JSON.parse(await download(page)), merged);
  await button(page, 'Back').click();
  await total(page, /11,260/).waitFor();
}));

test('cancel a sale, then apply it without changing a one-share holding’s unit price', t => withApp(t, async page => {
  await settings(page);
  await selectBackup(page, JSON.stringify({
    version: 1,
    wallets: [{name: 'Trading', colorName: 'sky', targetPercent: 100, items: [
      {name: 'One share', price: 300, quantity: 1, targetPercent: 50, isBalance: false},
      {name: 'Cash', price: 100, quantity: 1, targetPercent: 50, isBalance: true},
    ]}],
  }));
  await button(page, 'Merge').click();
  await button(page, 'Back').click();
  await total(page, /400\.00/).waitFor();
  await button(page, 'Invest & Rebalance').click();
  await button(page, '+$100').click();
  const confirm = page.getByRole('alertdialog');
  await button(page, 'Review trades').click();
  await button(confirm, 'Cancel').click();
  await confirm.waitFor({state: 'hidden'});
  await button(page, 'Back').click();
  await total(page, /400\.00/).waitFor();
  await page.getByRole('button', {name: /One share.*300\.00/}).waitFor();
  await page.getByRole('button', {name: /^Cash.*100\.00/}).waitFor();

  await button(page, 'Invest & Rebalance').click();
  await button(page, '+$100').click();
  await button(page, 'Review trades').click();
  await button(confirm, 'Apply to portfolio').click();
  await total(page, /500\.00/).waitFor();
  await settings(page);
  const saved = JSON.parse(await download(page)).portfolios[0].wallets[0].items;
  const share = saved.find(item => item.name === 'One share');
  const cash = saved.find(item => item.name === 'Cash');
  assert.equal(share.price, 300);
  assert.ok(Math.abs(share.quantity - 5 / 6) < 1e-10);
  assert.equal(cash.price, 250);
  assert.equal(cash.quantity, 1);
}));

async function restoreHoldings(page, wallets, amount) {
  await settings(page);
  await selectBackup(page, JSON.stringify({version: 1, wallets}));
  await button(page, 'Merge').click();
  await button(page, 'Back').click();
  await total(page, amount).waitFor();
}

const balance = (name, price, targetPercent) => ({
  name, price, targetPercent, quantity: 1, isBalance: true,
});

test('converting a holding to a cash balance preserves its value', t => withApp(t, async page => {
  await button(page, 'Load sample portfolio').click();
  await total(page, /10,460/).waitFor();
  await page.getByRole('button', {name: /^AAPL/}).click();
  const toggle = page.getByRole('switch', {name: /Track as a cash balance/});
  await toggle.click();
  assert.equal(await page.getByRole('textbox', {name: 'Balance', exact: true}).inputValue(), '1760');
  await toggle.click();
  assert.equal(await page.getByRole('textbox', {name: 'Unit price', exact: true}).inputValue(), '220');
  await toggle.click();
  await button(page, 'Save').click();
  await total(page, /10,460/).waitFor();
  await settings(page);
  const {items} = JSON.parse(await download(page)).portfolios[0].wallets.find(wallet => wallet.name === 'Stocks');
  const aapl = items.find(item => item.name === 'AAPL');
  assert.equal(aapl.price, 1760);
  assert.equal(aapl.quantity, 1);
  assert.equal(aapl.isBalance, true);
}));

test('a full backup restores the target basis and trade recommendations on a fresh profile', t => withApp(t, async page => {
  await settings(page);
  const mode = page.getByRole('switch', {name: /Targets per wallet/});
  await mode.click();
  await page.getByRole('switch', {name: /Targets per wallet/, checked: true}).waitFor();
  await button(page, 'Back').click();
  await button(page, 'Load sample portfolio').click();
  await total(page, /10,460/).waitFor();
  await button(page, 'Invest & Rebalance').click();
  const trade = page.getByRole('button', {name: /S&P 500 ETF.*Sell.*434\.40/});
  await trade.waitFor();
  await button(page, 'Back').click();
  await settings(page);
  const backup = await download(page);

  await withApp(t, async fresh => {
    await settings(fresh);
    await selectBackup(fresh, backup);
    await button(fresh, 'Replace').click();
    await fresh.getByText('Backup restored').first().waitFor({state: 'attached'});
    await fresh.getByRole('switch', {name: /Targets per wallet/, checked: true}).waitFor();
    await button(fresh, 'Back').click();
    await total(fresh, /10,460/).waitFor();
    await button(fresh, 'Invest & Rebalance').click();
    await fresh.getByRole('button', {name: /S&P 500 ETF.*Sell.*434\.40/}).waitFor();
  });
}));

test('portfolio and calculator show the same zero-deposit wallet-relative trades', t => withApp(t, async page => {
  await restoreHoldings(page, [
    {name: 'West', colorName: 'sky', targetPercent: 50, items: [balance('First asset', 80, 100)]},
    {name: 'East', colorName: 'emerald', targetPercent: 50, items: [balance('Second asset', 20, 100)]},
  ], /100\.00/);
  await settings(page);
  await page.getByRole('switch', {name: /Targets per wallet/}).click();
  await button(page, 'Keep numbers').click();
  await button(page, 'Back').click();
  const sale = page.getByRole('button', {name: /First asset.*Sell.*30\.00/});
  await sale.waitFor();
  await button(page, 'Invest & Rebalance').click();
  await sale.waitFor();
  const after = page.getByRole('img', {name: /After.*First asset: 50%/});
  await after.waitFor();
  await page.setViewportSize({width: 390, height: 844});
  await page.getByRole('button', {name: /Allocation comparison/}).click();
  await after.waitFor();
}));

test('a balanced cent plan can be reviewed and applied at zero deposit', t => withApp(t, async page => {
  await restoreHoldings(page, [
    {name: 'Trading', colorName: 'sky', targetPercent: 100, items: [
      balance('One', 1, 33.2), balance('Two', 1, 33.2), balance('Three', 1, 33.6),
    ]},
  ], /3\.00/);
  await button(page, 'Invest & Rebalance').click();
  await button(page, 'Review trades').click();
  const review = page.getByRole('alertdialog');
  await review.getByText(/Trading · One/).waitFor();
  await review.getByText(/Trading · Three/).waitFor();
  await button(review, 'Apply to portfolio').click();
  await total(page, /3\.00/).waitFor();
  await page.getByRole('button', {name: /Three.*1\.01/}).waitFor();
}));

test('buy-only plans show a review and can be undone', t => withApp(t, async page => {
  await restoreHoldings(page, [
    {name: 'Trading', colorName: 'sky', targetPercent: 100, items: [
      balance('Savings', 100, 100),
    ]},
  ], /100\.00/);
  await button(page, 'Invest & Rebalance').click();
  await page.getByRole('switch', {name: /Buy-only rebalancing/}).click();
  await page.getByRole('switch', {name: /Buy-only rebalancing/, checked: true}).waitFor();
  await button(page, '+$100').click();
  await button(page, 'Review trades').click();
  const review = page.getByRole('alertdialog');
  await review.getByText(/Trading · Savings/).waitFor();
  await button(review, 'Cancel').click();
  await button(page, 'Review trades').click();
  await button(review, 'Apply to portfolio').click();
  await total(page, /200\.00/).waitFor();
  await button(page, 'Undo').click();
  await total(page, /100\.00/).waitFor();
}));

test('a sale keeps its proceeds in the selected wallet and Undo restores both sides', t => withApp(t, async page => {
  await settings(page);
  await selectBackup(page, JSON.stringify({
    version: 1, wallets: [
      {name: 'Trading', colorName: 'sky', targetPercent: -1, items: [
        {name: 'Fund', price: 100, quantity: 1, targetPercent: 50, isBalance: false},
      ]},
      {name: 'Reserve', colorName: 'amber', targetPercent: -1, items: []},
    ],
  }));
  await button(page, 'Merge').click();
  await button(page, 'Back').click();
  await button(page, 'Invest & Rebalance').click();
  await button(page, 'Review trades').click();
  const review = page.getByRole('alertdialog');
  await review.getByRole('button', {name: /Keep sale proceeds in wallet/}).click();
  await page.getByRole('menuitem', {name: 'Reserve', exact: true}).click();
  await button(review, 'Apply to portfolio').click();
  await total(page, /100\.00/).waitFor();
  await page.getByRole('button', {name: /Edit a Wallet RESERVE.*50\.00/}).waitFor();
  await page.getByRole('button', {name: /Unallocated cash.*50\.00/}).waitFor();
  await button(page, 'Undo').click();
  await page.getByRole('button', {name: /^Fund.*100\.00/}).waitFor();
  assert.equal(await page.getByRole('button', {name: /^Unallocated cash/}).count(), 0);
}));

test('wallet targets enable the first deposit before any holdings exist', t => withApp(t, async page => {
  await settings(page);
  await selectBackup(page, JSON.stringify({version: 1, wallets: [
    {name: 'Growth', colorName: 'sky', targetPercent: 60, items: []},
    {name: 'Reserve', colorName: 'amber', targetPercent: 40, items: []},
  ]}));
  await button(page, 'Merge').click();
  await button(page, 'Back').click();
  await button(page, 'Invest & Rebalance').click();
  await button(page, '+$100').click();
  await page.getByRole('button', {name: /Growth.*Buy \$60.00/}).waitFor();
  await page.getByRole('button', {name: /Reserve.*Buy \$40.00/}).waitFor();
}));

test('Back and Save return an asset opened from All items to the list', t => withApp(t, async page => {
  await button(page, 'Load sample portfolio').click();
  await page.getByRole('button', {name: /All items/}).click();
  for (const action of ['Back', 'Save']) {
    await page.getByRole('button', {name: /^S&P 500 ETF/}).click();
    await button(page, action).click();
    await page.getByRole('heading', {name: 'All items', exact: true}).waitFor();
  }
}));

test('temporary storage warns before entry and keeps the warning in Settings', async t => {
  const page = await browser.newPage({locale: 'en-US'});
  t.after(() => page.close());
  await page.route('**/drift_worker.js', route => route.abort());
  await page.addInitScript(() => Object.defineProperty(window, 'indexedDB', {value: undefined}));
  await page.goto(origin);
  await page.locator('flt-semantics-placeholder').evaluate(element => element.click());
  await button(page, 'Load sample portfolio').waitFor();
  const warning = page.getByRole('status', {name: /Temporary storage.*Export a backup/});
  await warning.waitFor({state: 'attached'});
  await button(page, 'Load sample portfolio').click();
  await total(page, /10,460/).waitFor();
  await settings(page);
  await warning.waitFor({state: 'attached'});
  assert.equal(JSON.parse(await download(page)).portfolios[0].wallets.length, 3);
});

test('a rename preserves a price edited in another tab', async t => {
  const context = await browser.newContext({locale: 'en-US', acceptDownloads: true});
  t.after(() => context.close());
  async function openTab() {
    const page = await context.newPage();
    await page.goto(origin);
    await page.locator('flt-semantics-placeholder').evaluate(element => element.click());
    return page;
  }
  const editor = await openTab();
  await button(editor, 'Load sample portfolio').click();
  await editor.getByRole('button', {name: /^S&P 500 ETF/}).click();
  const quotes = await openTab();
  await button(quotes, 'Update price').first().click();
  await quotes.getByRole('textbox', {name: 'Unit price'}).fill('5000');
  await button(quotes, 'Save').click();
  await total(quotes, /11,260/).waitFor();
  await editor.getByRole('textbox', {name: 'Name', exact: true}).fill('Renamed ETF');
  await button(editor, 'Save').click();
  await total(editor, /11,260/).waitFor();
  await settings(editor);
  const stocks = JSON.parse(await download(editor)).portfolios[0].wallets.find(w => w.name === 'Stocks');
  assert.equal(stocks.items.find(i => i.name === 'Renamed ETF').price, 5000);
});

test('converting sample targets preserves trades and shows the wallet buy-only minimum', t => withApp(t, async page => {
  await page.setViewportSize({width: 390, height: 844});
  await button(page, 'Load sample portfolio').click();
  await settings(page);
  const mode = page.getByRole('switch', {name: /Targets per wallet/});
  await mode.click();
  await button(page, 'Cancel').click();
  await page.getByRole('switch', {name: /Targets per wallet/, checked: false}).waitFor();
  await mode.click();
  await button(page, 'Convert targets').click();
  await button(page, 'Back').click();
  await button(page, 'Invest & Rebalance').click();
  await page.getByRole('button', {name: /S&P 500 ETF.*Sell.*16\.00/}).waitFor();
  await button(page, 'How trades are calculated').click();
  await page.getByRole('alertdialog').getByText(/shares of each wallet/).waitFor();
  await button(page, 'Close').click();
  await page.getByRole('switch', {name: /Buy-only/}).click();
  await button(page, 'Use').click();
  await page.getByRole('button', {name: /S&P 500 ETF.*Buy.*1,466\.67/}).waitFor();
  assert.equal(await page.getByRole('textbox').first().inputValue(), '3706.67');
}));

test('conflicting targets explain the active basis before and during review', t => withApp(t, async page => {
  await restoreHoldings(page, [
    {name: 'West', colorName: 'sky', targetPercent: 60, items: [balance('First asset', 80, 40)]},
    {name: 'East', colorName: 'emerald', targetPercent: 40, items: [balance('Second asset', 20, 60)]},
  ], /100\.00/);
  const warning = /Wallet and asset targets disagree/;
  assert.match(await page.locator('body').ariaSnapshot(), warning);
  await button(page, 'Invest & Rebalance').click();
  await button(page, 'Review trades').waitFor();
  assert.match(await page.locator('body').ariaSnapshot(), warning);
  await button(page, 'Review trades').click();
  await page.getByRole('alertdialog').waitFor();
  assert.match(await page.getByRole('alertdialog').ariaSnapshot(), warning);
}));
