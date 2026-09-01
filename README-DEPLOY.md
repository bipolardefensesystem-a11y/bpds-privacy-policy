# Deploying the privacy policy to GitHub Pages

**Live at <https://bipolardefensesystem-a11y.github.io/bpds-privacy-policy/>**
— already deployed. This note is for the next update, not first-time
setup.

This folder is its own tiny git repo (separate from the main app repo
— `index.html` here is a copy of `../privacy-policy.html`), pushed to
its own public GitHub repo (`bipolardefensesystem-a11y/bpds-privacy-policy`)
so hosting a privacy policy doesn't mean making the whole Bipolar
Defense System source public.

Getting here needed your own GitHub auth, which I can't do myself:
you added an SSH public key to your GitHub account
(Settings → SSH and GPG keys), which let me push over SSH — with an
`origin` remote already pointing at `git@github.com:bipolardefensesystem-a11y/bpds-privacy-policy.git`
and that same SSH key already configured in this machine's
`~/.ssh/config`, a future push from here needs no further setup.

## Keeping it in sync

If you ever edit `../privacy-policy.html` (the source of truth), copy
it back over `index.html` here and push again:

```bash
cp ../privacy-policy.html index.html
git add index.html
git commit -m "Update privacy policy"
git push
```
