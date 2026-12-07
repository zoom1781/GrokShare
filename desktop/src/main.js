const path = require('node:path');
const {
  app, BrowserWindow, WebContentsView, Menu, ipcMain, clipboard, dialog, shell, net,
} = require('electron');
const { parseShareUrl, HOME } = require('./shareUrl');
const { checkForUpdate } = require('./updates');

const TOOLBAR_HEIGHT = 44;
const isMac = process.platform === 'darwin';

let win = null;
let page = null; // WebContentsView showing grok.com
let shareDialog = null;

// Electron's default user agent names Electron; some sign-in pages refuse it.
function browserUserAgent(ua) {
  return ua.replace(/\sElectron\/\S+/, '').replace(/\sgrokshare\/\S+/i, '');
}

function layout() {
  if (!win || !page) return;
  const [width, height] = win.getContentSize();
  page.setBounds({ x: 0, y: TOOLBAR_HEIGHT, width, height: Math.max(0, height - TOOLBAR_HEIGHT) });
}

function sendNavState() {
  if (!win || !page) return;
  const wc = page.webContents;
  win.webContents.send('nav-state', {
    canGoBack: wc.navigationHistory.canGoBack(),
    canGoForward: wc.navigationHistory.canGoForward(),
    loading: wc.isLoading(),
  });
}

function loadInPage(url) {
  if (page && /^https?:/i.test(url)) page.webContents.loadURL(url);
}

function createWindow() {
  win = new BrowserWindow({
    width: 1180,
    height: 780,
    minWidth: 900,
    minHeight: 600,
    title: 'GrokShare',
    backgroundColor: '#111111',
    titleBarStyle: isMac ? 'hiddenInset' : 'default',
    webPreferences: {
      preload: path.join(__dirname, 'preload-toolbar.js'),
      contextIsolation: true,
      sandbox: true,
    },
  });
  win.loadFile(path.join(__dirname, 'toolbar.html'), { query: { platform: process.platform } });

  page = new WebContentsView({
    webPreferences: { contextIsolation: true, sandbox: true, partition: 'persist:grok' },
  });
  win.contentView.addChildView(page);
  const wc = page.webContents;
  wc.setUserAgent(browserUserAgent(wc.getUserAgent()));

  // Sign-in and share links often open a new window: keep them in this one.
  wc.setWindowOpenHandler(({ url }) => {
    loadInPage(url);
    return { action: 'deny' };
  });
  for (const evt of ['did-navigate', 'did-navigate-in-page', 'did-start-loading', 'did-stop-loading']) {
    wc.on(evt, sendNavState);
  }
  wc.on('page-title-updated', (_e, title) => win?.setTitle(title?.trim() || 'GrokShare'));

  win.on('resize', layout);
  win.once('ready-to-show', layout);
  layout();
  wc.loadURL(HOME);

  win.on('closed', () => { win = null; page = null; });
}

function openShareDialog() {
  if (!win) return;
  if (shareDialog) { shareDialog.focus(); return; }
  const clip = clipboard.readText();
  const prefill = parseShareUrl(clip) ? clip.trim() : '';

  shareDialog = new BrowserWindow({
    parent: win,
    modal: true,
    width: 480,
    height: 210,
    resizable: false,
    minimizable: false,
    maximizable: false,
    show: false,
    title: 'Open Share Link',
    autoHideMenuBar: true,
    webPreferences: {
      preload: path.join(__dirname, 'preload-share.js'),
      contextIsolation: true,
      sandbox: true,
    },
  });
  shareDialog.loadFile(path.join(__dirname, 'share.html'), { query: { prefill } });
  shareDialog.once('ready-to-show', () => shareDialog?.show());
  shareDialog.on('closed', () => { shareDialog = null; });
}

ipcMain.on('nav', (_e, action) => {
  if (!page) return;
  const h = page.webContents.navigationHistory;
  if (action === 'back' && h.canGoBack()) h.goBack();
  else if (action === 'forward' && h.canGoForward()) h.goForward();
  else if (action === 'reload') page.webContents.reload();
  else if (action === 'share') openShareDialog();
});

ipcMain.handle('share-submit', (_e, text) => {
  const url = parseShareUrl(text);
  if (!url) {
    return 'Enter a valid Grok share link (grok.com/share/…, grok.x.ai/share/…, or share.x.ai/…).';
  }
  loadInPage(url);
  shareDialog?.close();
  return null;
});
ipcMain.on('share-cancel', () => shareDialog?.close());

function buildMenu() {
  const template = [
    ...(isMac ? [{ role: 'appMenu' }] : []),
    {
      label: 'File',
      submenu: [
        { label: 'Open Share Link…', accelerator: 'Ctrl+K', click: openShareDialog },
        { type: 'separator' },
        isMac ? { role: 'close' } : { role: 'quit' },
      ],
    },
    { role: 'editMenu' },
    {
      label: 'View',
      submenu: [
        { label: 'Back', accelerator: isMac ? 'Cmd+[' : 'Alt+Left', click: () => ipcMain.emit('nav', null, 'back') },
        { label: 'Forward', accelerator: isMac ? 'Cmd+]' : 'Alt+Right', click: () => ipcMain.emit('nav', null, 'forward') },
        { label: 'Reload', accelerator: 'CmdOrCtrl+R', click: () => ipcMain.emit('nav', null, 'reload') },
        { label: 'Home', click: () => loadInPage(HOME) },
        { type: 'separator' },
        { role: 'resetZoom' }, { role: 'zoomIn' }, { role: 'zoomOut' },
        { type: 'separator' },
        { role: 'togglefullscreen' },
      ],
    },
    { role: 'windowMenu' },
    {
      role: 'help',
      submenu: [{ label: 'Check for Updates…', click: () => checkForUpdate({ net, dialog, shell, app, manual: true }) }],
    },
  ];
  Menu.setApplicationMenu(Menu.buildFromTemplate(template));
}

if (!app.requestSingleInstanceLock()) {
  app.quit();
} else {
  app.on('second-instance', () => {
    if (win) { if (win.isMinimized()) win.restore(); win.focus(); }
  });

  app.whenReady().then(() => {
    buildMenu();
    createWindow();
    setTimeout(() => checkForUpdate({ net, dialog, shell, app, manual: false }), 4000);
    app.on('activate', () => { if (!win) createWindow(); });
  });

  app.on('window-all-closed', () => { if (!isMac) app.quit(); });
}
