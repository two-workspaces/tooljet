# Deploy and Host ToolJet on Railway

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/deploy/tooljet-server?referralCode=sLjDXb&utm_medium=integration&utm_source=button&utm_campaign=tooljet)

[ToolJet](https://github.com/ToolJet/ToolJet) is an open-source low-code platform for building internal tools: drag together admin panels, dashboards, CRUD apps and approval flows on top of your databases and APIs, with JavaScript and Python where you need them and a built-in database for your own tables. This template runs ToolJet Community Edition (the official image, pinned to an LTS release) with its own Postgres and PostgREST, and creates the first administrator for you on the first boot.

## About Hosting ToolJet

- **Yours from the first second.** A fresh ToolJet lets its first visitor create the workspace and become its administrator. Here the administrator is created from `TOOLJET_ADMIN_EMAIL` and the generated `TOOLJET_ADMIN_PASSWORD` on a private port before the public one opens, and public sign-up is off (`DISABLE_SIGNUPS=true`): the admin invites people.
- **Three services.** ToolJet (server and web app, with its job queue's Redis bundled inside), Postgres for ToolJet's own data and for ToolJet Database, and PostgREST, which ToolJet Database queries go through. Everything is kept in Postgres on a Railway volume, so apps, data sources and tables survive redeploys and upgrades.
- **Secrets generated.** The lockbox key that encrypts data source credentials, the cookie secret and the PostgREST secret are generated at deploy.
- **A clear page instead of a crash loop.** If a secret or the admin login is malformed, a database variable is missing, or the service has less than 0.5 GB of memory, the service shows a page that says what to fix.

## Common Use Cases

- Admin panels and back-office tools over an existing Postgres, MySQL or MongoDB database
- Internal dashboards that pull from REST and GraphQL APIs, Google Sheets, Stripe or Airtable
- Approval flows, request forms and support consoles for an operations team
- Quick CRUD apps on ToolJet Database, without setting up a database of your own

## Dependencies for ToolJet Hosting

- Postgres (included)
- PostgREST (included)

### Deployment Dependencies

- [ToolJet on GitHub](https://github.com/ToolJet/ToolJet)
- [ToolJet self-hosting documentation](https://docs.tooljet.com/docs/setup/docker)
- [Template source on GitHub](https://github.com/two-workspaces/tooljet)

### Implementation Details

**Sign in.** Wait for the first deploy to finish (the first boot creates both databases and runs the migrations, a few minutes), open the ToolJet service's domain, and log in with `TOOLJET_ADMIN_EMAIL` and `TOOLJET_ADMIN_PASSWORD` from the service's **Variables** tab. Change the password in your profile: editing the variable later has no effect.

**Add users.** Open **Workspace settings > Users** and invite each person. Without email set up, ToolJet shows the invitation link for you to send yourself. To let anyone sign up instead, set `DISABLE_SIGNUPS=false`.

**Email (optional).** Set `SMTP_DOMAIN`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD` and `DEFAULT_FROM_EMAIL` (upstream's variable names). Railway opens outbound SMTP on the Pro plan only; on other plans use a provider with an HTTP API or skip email.

**Custom domain.** Add it to the ToolJet service, set `TOOLJET_HOST` to `https://your.domain`, and redeploy.

**Keep the keys.** `LOCKBOX_MASTER_KEY` encrypts every saved data source credential. Don't change it once ToolJet has data, and keep a copy with your backups.

**Resources.** Measured on Railway: ToolJet uses about 0.35 GB at rest and 0.45–0.5 GB while building apps, Postgres 0.1–0.3 GB and PostgREST under 0.1 GB, so about 0.5 GB at rest and 0.9 GB busy for the three services together. ToolJet sizes Node's memory to the service's limit, so it also runs within the Free plan's 0.5 GB per service; for a team building many apps, give the ToolJet service 1 GB or more. Below 0.5 GB the service shows a page saying so instead of restarting in a loop.

Notes and limits:

- Back up the Postgres volume before upgrades: Railway volumes aren't a portable backup.
- Each template update pins a newer ToolJet LTS release; database migrations run on the next boot.
- Features of ToolJet's paid editions (SSO beyond Google/GitHub, audit logs, multi-environment, Git sync) are not part of Community Edition.
- ToolJet is AGPL-3.0. This template's wrapper files are MIT. ToolJet is a trademark of ToolJet Solutions; this template is not affiliated with ToolJet.

## Why Deploy ToolJet on Railway?

Railway is a singular platform to deploy your infrastructure stack. Railway will host your infrastructure so you don't have to deal with configuration, while allowing you to vertically and horizontally scale it.

By deploying ToolJet on Railway, you are one step closer to supporting a complete full-stack application with minimal burden. Host your servers, databases, AI agents, and more on Railway.
