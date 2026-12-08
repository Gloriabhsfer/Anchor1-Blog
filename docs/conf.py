"""Build the checked-in Markdown as the version-matched documentation site."""
from pathlib import Path

DOCS = Path(__file__).resolve().parent
ROOT = DOCS.parent
project = "Anchor 1"
paper_subtitle = "Precise and Stable Humanoid Control for Whole-Body Manipulation"
paper_title = f"{project}: {paper_subtitle}"
author = "Archon Robotics"
copyright = "2026, Archon Robotics; see repository LICENSE and NOTICE"
release = (ROOT / "VERSION").read_text().strip()
extensions = ["myst_parser", "sphinx_copybutton", "sphinxcontrib.mermaid"]
source_suffix = {".md": "markdown"}
root_doc = "index"
language = "en"
myst_enable_extensions = ["colon_fence", "deflist"]
myst_heading_anchors = 6
myst_fence_as_directive = ["mermaid"]
exclude_patterns = ["build", "_build", "_static/**", "_templates/**"]
templates_path = ["_templates"]
html_sidebars = {"**": ["anchor-brand.html", "icon-links.html",
                         "search-button-field.html", "anchor-sidebar.html"]}
html_theme = "sphinx_book_theme"
html_title = f"{paper_title} · Documentation"
html_favicon = "_static/anchor-emoji.svg"
html_context = {"anchor_paper_title": paper_title,
                "anchor_paper_subtitle": paper_subtitle}
html_static_path = ["_static"]
html_css_files = ["anchor.css"]
html_theme_options = {
    "show_toc_level": 2,
    "show_navbar_depth": 1,
    "show_prev_next": False,
}
html_show_sourcelink = True
html_copy_source = True
# Mermaid diagrams are enhancement-only; the accompanying prose is authoritative.
mermaid_version = "11.4.1"


def language_navigation(app, pagename, templatename, context, doctree):
    """Use each language's existing toctree as the sole sidebar source."""
    from sphinx import addnodes

    chinese = pagename.endswith(".zh")
    home = "index.zh" if chinese else "index"
    groups = []
    for tree in app.env.get_doctree(home).findall(addnodes.toctree):
        if not tree.get("caption"):
            continue
        pages = []
        for title, name in tree["entries"]:
            pages.append({"name": name, "title": title or name})
        groups.append({"title": tree["caption"], "pages": pages})
    context["anchor_navigation"] = groups
    context["anchor_home"] = home
    context["anchor_home_title"] = "文档首页" if chinese else "Documentation home"
    context["anchor_language"] = "zh" if chinese else "en"
    canonical = pagename.removesuffix(".zh").removesuffix(".en")
    context["anchor_english"] = canonical if canonical in app.env.found_docs else "index"
    other = canonical + ".zh"
    context["anchor_chinese"] = other if other in app.env.found_docs else "index.zh"


def setup(app):
    app.connect("html-page-context", language_navigation, priority=100)
