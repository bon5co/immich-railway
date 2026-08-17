// Re-apply the admin password on every boot so a Railway redeploy is a working
// password reset. Upstream exposes no non-interactive path for this
// (`immich-admin reset-admin-password` is an interactive prompt), so we update
// the bcrypt hash directly with the image's own bundled bcrypt + pg.
const { Client } = require('pg');
const bcrypt = require('bcrypt');

(async () => {
  const password = process.env.IMMICH_ADMIN_PASSWORD;
  const email = process.env.IMMICH_ADMIN_EMAIL;
  if (!password || !email) {
    console.error('[railway] rotate-admin: missing IMMICH_ADMIN_PASSWORD/EMAIL');
    process.exit(1);
  }
  const hash = bcrypt.hashSync(password, 10); // SALT_ROUNDS = 10 (immich constants.ts)

  const client = new Client({
    host: process.env.DB_HOSTNAME,
    port: parseInt(process.env.DB_PORT || '5432', 10),
    user: process.env.DB_USERNAME,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_DATABASE_NAME,
  });
  await client.connect();
  // updatedAt/updateId are maintained by DB triggers; only touch the password.
  const res = await client.query(
    'UPDATE "user" SET password = $1, "shouldChangePassword" = false WHERE email = $2 AND "isAdmin" = true',
    [hash, email],
  );
  console.log(`[railway] rotate-admin: updated ${res.rowCount} admin row(s)`);
  await client.end();
  if (res.rowCount === 0) {
    console.error('[railway] rotate-admin: no admin row matched IMMICH_ADMIN_EMAIL; password unchanged');
    process.exit(1);
  }
})().catch((e) => {
  console.error('[railway] rotate-admin failed:', e.message || e);
  process.exit(1);
});
