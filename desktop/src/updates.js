// Checks GitHub Releases. If a newer version exists, offers to open the
// download page. It never replaces the app by itself, so a bad release
// can't silently reach every installed copy.
const fs = require('node:fs');
const path = require('node:path');

const REPO = 'zoom1781/GrokShare';

function skipFile(app) {
  return path.join(app.getPath('userData'), 'skipped-update.txt');
}
function skippedVersion(app) {
  try { return fs.readFileSync(skipFile(app), 'utf8').trim(); } catch { return ''; }
}

function isNewer(remote, local) {
  const r = String(remote).split('.').map((n) => parseInt(n, 10) || 0);
  const l = String(local).split('.').map((n) => parseInt(n, 10) || 0);
  for (let i = 0; i < Math.max(r.length, l.length); i++) {
    const a = r[i] ?? 0;
    const b = l[i] ?? 0;
    if (a !== b) return a > b;
  }
  return false;
}

async function checkForUpdate({ net, dialog, shell, app, manual }) {
  try {
    const res = await net.fetch(`https://api.github.com/repos/${REPO}/releases/latest`, {
      headers: { Accept: 'application/vnd.github+json', 'User-Agent': 'GrokShare-Updater' },
    });
    if (!res.ok) throw new Error(`GitHub answered ${res.status}`);
    const release = await res.json();
    const remote = String(release.tag_name || '').replace(/^v/i, '');
    if (!isNewer(remote, app.getVersion())) {
      if (manual) await dialog.showMessageBox({ message: 'GrokShare is up to date.', detail: `Version ${app.getVersion()}` });
      return;
    }
    if (!manual && skippedVersion(app) === remote) return;
    const { response } = await dialog.showMessageBox({
      type: 'info',
      message: `GrokShare ${remote} is available`,
      detail: `You have ${app.getVersion()}. You can keep using this version; updating is optional.`,
      buttons: ['Keep Going', 'Download Update', 'Skip This Version'],
      defaultId: 0,
      cancelId: 0,
    });
    if (response === 1 && /^https:\/\/github\.com\//.test(release.html_url)) {
      shell.openExternal(release.html_url);
    } else if (response === 2) {
      try { fs.writeFileSync(skipFile(app), remote); } catch { /* not critical */ }
    }
  } catch (err) {
    if (manual) dialog.showMessageBox({ type: 'warning', message: 'Could not check for updates.', detail: String(err.message || err) });
  }
}

module.exports = { checkForUpdate, isNewer };
