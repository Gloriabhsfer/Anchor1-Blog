# Anchor 1 Documentation

[English](README.md) · [中文](README.zh.md) · [Documentation source](docs/index.md)

This repository builds the English and Chinese Anchor 1 documentation with Sphinx.
The documentation is synchronized from [Anchor1-temp, release/anchor_1_release_v0](https://github.com/lzpyx/Anchor1-temp/tree/98d94cf4df16f546a1e46b2cdc98929ed408975e/docs),
source commit `98d94cf4df16f546a1e46b2cdc98929ed408975e`.
Code and model links point to that source revision. The two motion-library READMEs
are included for the documentation build; model weights and recordings are not bundled.

## Preview locally

Use Python 3.11 or newer, from this repository root:

```bash
python3.11 -m venv .venv-docs
.venv-docs/bin/python -m pip install -r docs/requirements.txt
.venv-docs/bin/python -m sphinx -W --keep-going -b html -d docs/build/doctrees docs docs/build/html
.venv-docs/bin/python scripts/check_docs_site.py docs/build/html
.venv-docs/bin/python -m http.server 8321 --bind 127.0.0.1 --directory docs/build/html
```

Open http://127.0.0.1:8321/. The default language is English; each page links to Chinese.

## Publish to GitHub Pages

1. In **Settings → Pages → Build and deployment**, select **GitHub Actions** as the source.
2. Open **Actions → documentation → Run workflow**, select `main`, and check
   **Publish reviewed documentation to GitHub Pages**.
3. Run the workflow. The successful `publish` job displays the deployed website URL.
4. If deployment is blocked by environment rules, allow `main` in the `github-pages` environment.

Pushes and pull requests build and check the site and upload a `documentation-preview`
artifact. Publishing requires the manual `publish` input. Only generated
`docs/build/html/` is deployed.

## Updating the documentation

Sync public documentation and its assets from a selected source release. Update
this README's source revision and `SOURCE_REF` in `docs/conf.py` together; code links
must use the source commit, not this documentation repository's commit. Keep links
to code, configuration and model files pointed at the source repository. Sync the
two included motion-library READMEs when their source changes. Build and run the link
checker before publishing. Internal review reports and delivery records stay outside
this documentation repository.

## License

Archon documentation uses [Apache-2.0](LICENSE). Attribution is retained in
[NOTICE](NOTICE) and [asset credits](docs/_static/ASSET_CREDITS.txt).
Model, asset and SDK terms are documented in the source repository and their own deliveries.
