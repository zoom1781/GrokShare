// Port of GrokShareURL.swift: turns pasted text into a Grok share URL, or null.
const ALLOWED_HOSTS = new Set([
  'grok.com',
  'www.grok.com',
  'grok.x.ai',
  'www.grok.x.ai',
  'share.x.ai',
]);

const HOME = 'https://grok.com';

function parseShareUrl(raw) {
  const trimmed = String(raw ?? '').trim();
  if (!trimmed) return null;

  let withScheme;
  if (/^https?:\/\//i.test(trimmed)) {
    withScheme = trimmed;
  } else if (trimmed.includes('://')) {
    return null;
  } else {
    withScheme = `https://${trimmed}`;
  }

  let url;
  try {
    url = new URL(withScheme);
  } catch {
    return null;
  }

  const host = url.hostname.toLowerCase();
  if (!ALLOWED_HOSTS.has(host)) return null;

  url.protocol = 'https:';
  url.hash = '';

  if (host === 'share.x.ai') {
    if (url.pathname === '' || url.pathname === '/') return null;
    return url.toString();
  }

  const path = url.pathname.toLowerCase();
  if (!path.startsWith('/share/')) return null;
  if (path.slice('/share/'.length).replace(/\//g, '') === '') return null;
  return url.toString();
}

module.exports = { parseShareUrl, HOME, ALLOWED_HOSTS };
