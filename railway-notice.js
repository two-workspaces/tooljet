// Serves one page that says what to fix, with 200 on every path (the healthcheck included),
// so a misconfigured deploy shows the reason instead of restarting in a loop.
const http = require('http');
const reason = process.argv[2] || 'ToolJet could not start.';
const esc = (s) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const page = `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>ToolJet needs attention</title><style>body{font:16px/1.5 system-ui,sans-serif;max-width:40rem;margin:4rem auto;padding:0 1rem;color:#222}
code{background:#f2f2f2;padding:.1rem .3rem;border-radius:3px}</style></head><body>
<h1>ToolJet is not running</h1><p>${esc(reason)}</p>
<p>Fix it in the ToolJet service's <b>Variables</b> or <b>Settings</b> tab on Railway, then redeploy. Nothing has been changed.</p>
</body></html>`;
http.createServer((req, res) => {
  res.writeHead(200, { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store' });
  res.end(page);
}).listen(parseInt(process.env.PORT || '3000', 10), '::', () => console.log('notice page up: ' + reason));
