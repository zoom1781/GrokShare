const test = require('node:test');
const assert = require('node:assert');
const { parseShareUrl } = require('./shareUrl');

test('accepts modern share links', () => {
  assert.strictEqual(parseShareUrl('https://grok.com/share/abc123'), 'https://grok.com/share/abc123');
  assert.strictEqual(parseShareUrl('  grok.com/share/abc  '), 'https://grok.com/share/abc');
  assert.strictEqual(parseShareUrl('http://grok.x.ai/share/x#frag'), 'https://grok.x.ai/share/x');
});

test('accepts legacy share.x.ai links', () => {
  assert.strictEqual(parseShareUrl('share.x.ai/abc'), 'https://share.x.ai/abc');
  assert.strictEqual(parseShareUrl('https://share.x.ai/'), null);
});

test('rejects non-share or foreign links', () => {
  for (const bad of ['', 'https://grok.com', 'https://grok.com/share/', 'https://evil.com/share/x',
    'ftp://grok.com/share/x', 'javascript://grok.com/share/x', 'https://grok.com.evil.com/share/x']) {
    assert.strictEqual(parseShareUrl(bad), null, bad);
  }
});
