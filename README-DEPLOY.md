# Deploying the privacy policy to GitHub Pages

This folder is its own tiny git repo (already committed, just
`index.html` — a copy of `../privacy-policy.html`) sized to become its
own public GitHub repo, so hosting a privacy policy doesn't mean
making the whole Bipolar Defense System source public.

I didn't push this myself — pushing means creating a repo and
authenticating as you on GitHub, which is yours to do, not mine.
Three steps, about two minutes:

## 1. Create the GitHub repo

Go to <https://github.com/new> and create a repo:
- Name: `bpds-privacy-policy` (or anything you like — it'll show up
  in the URL)
- **Public** (required for free GitHub Pages)
- Don't initialize with a README/license/gitignore — this folder
  already has its one commit ready to go

## 2. Push this folder

From this exact folder (`android/store-listing/pages-site/`):

```bash
git remote add origin https://github.com/YOUR_USERNAME/bpds-privacy-policy.git
git branch -M main
git push -u origin main
```

## 3. Turn on Pages

In the new repo on GitHub: **Settings → Pages** → under "Build and
deployment," set Source to **Deploy from a branch**, branch **main**,
folder **/ (root)** → Save.

GitHub will publish it at:

```
https://YOUR_USERNAME.github.io/bpds-privacy-policy/
```

(takes a minute or two to go live the first time). That's the URL to
paste into Play Console's required "Privacy policy" field on the
App content page.

## Keeping it in sync

If you ever edit `../privacy-policy.html` (the source of truth), copy
it back over `index.html` here and push again:

```bash
cp ../privacy-policy.html index.html
git add index.html
git commit -m "Update privacy policy"
git push
```
