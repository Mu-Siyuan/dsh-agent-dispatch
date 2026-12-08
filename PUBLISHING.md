# Publishing

## npm (package-name install)

The name `dsh-agent-dispatch` was checked against the public npm registry and was available at packaging time. If yours is taken, change `name` in `package.json`.

```bash
npm login
npm publish --access public
```

Verify:

```bash
npm view dsh-agent-dispatch version
```

Then in DSH: **Plugins → Add plugin → `dsh-agent-dispatch`**.

To release a new version later:

```bash
npm version patch
npm publish --access public
```

## GitHub (repository-URL install)

This folder is a ready Git project. From this directory:

```bash
git init
git add .
git commit -m "feat: dsh-agent-dispatch 1.0.0"
git branch -M main
git remote add origin https://github.com/Mu-Siyuan/dsh-agent-dispatch.git
git push -u origin main
```

Then DSH can install from:

```
https://github.com/<your-account>/dsh-agent-dispatch
```

## GitHub Actions auto-publish (optional)

`.github/workflows/publish.yml` publishes on `v*` tags using an `NPM_TOKEN` repository secret. Create the secret in GitHub → Settings → Secrets and variables → Actions.
