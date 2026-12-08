// Creates the first administrator through ToolJet's own onboarding endpoint on the internal
// port, so no stranger can claim a fresh instance. Exits 0 on success.
const body = JSON.stringify({
  email: process.env.TOOLJET_ADMIN_EMAIL,
  name: process.env.TOOLJET_ADMIN_NAME || 'Admin',
  password: process.env.TOOLJET_ADMIN_PASSWORD,
  workspaceName: process.env.TOOLJET_WORKSPACE_NAME || 'My workspace',
});
fetch(`http://127.0.0.1:${process.argv[2]}/api/onboarding/setup-super-admin`, {
  method: 'POST', headers: { 'content-type': 'application/json' }, body,
}).then(async (r) => {
  const t = await r.text();
  if (r.ok) { console.log('railway: first administrator created for ' + process.env.TOOLJET_ADMIN_EMAIL); process.exit(0); }
  console.error(`railway: admin setup answered ${r.status}: ${t.slice(0, 300)}`); process.exit(1);
}).catch((e) => { console.error('railway: admin setup failed: ' + e.message); process.exit(1); });
