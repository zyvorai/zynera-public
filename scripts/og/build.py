"""Regenerate social/og.png and apple-touch-icon.png. Needs Playwright: python3 scripts/og/build.py"""
import pathlib
from playwright.sync_api import sync_playwright
root = pathlib.Path(__file__).resolve().parents[2]
svg = (root / "site/favicon.svg").read_text().replace('rx="15"', 'rx="0"')
with sync_playwright() as p:
    b = p.chromium.launch()
    pg = b.new_page(viewport={"width": 1200, "height": 630})
    pg.goto((root / "scripts/og/og.html").as_uri())
    pg.screenshot(path=str(root / "site/social/og.png"))
    pg = b.new_page(viewport={"width": 180, "height": 180})
    pg.set_content(f'<body style="margin:0">{svg.replace("<svg ", "<svg width=180 height=180 ", 1)}</body>')
    pg.screenshot(path=str(root / "site/apple-touch-icon.png"))
    b.close()
