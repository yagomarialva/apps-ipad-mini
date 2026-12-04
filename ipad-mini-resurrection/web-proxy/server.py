import html
import os
import threading
import time
import urllib.parse
from typing import Optional

import httpx
from bs4 import BeautifulSoup
from fastapi import FastAPI, Form, Query
from fastapi.responses import HTMLResponse, RedirectResponse, Response
from playwright.sync_api import sync_playwright
from readability import Document

CHROME_PATH = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
USER_AGENT = (
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
    "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"
)

app = FastAPI(title="iPad Mini Remote Rendering Proxy")


class BrowserSession:
    """Thread-safe Playwright Headless Chrome session for interactive mode."""

    def __init__(self) -> None:
        self._lock = threading.Lock()
        self._pw = None
        self._browser = None
        self._page = None
        self.current_url = "https://duckduckgo.com"
        self.last_jpeg = b""

    def _ensure_page(self):
        if self._page is None:
            self._pw = sync_playwright().start()
            launch_kwargs = {"headless": True}
            if os.path.exists(CHROME_PATH):
                launch_kwargs["executable_path"] = CHROME_PATH
            self._browser = self._pw.chromium.launch(**launch_kwargs)
            ctx = self._browser.new_context(
                viewport={"width": 1024, "height": 680},
                user_agent=USER_AGENT,
                device_scale_factor=1,
            )
            self._page = ctx.new_page()
            self._page.set_default_timeout(15000)

    def navigate(self, url: str) -> bytes:
        with self._lock:
            self._ensure_page()
            try:
                self._page.goto(url, wait_until="domcontentloaded", timeout=15000)
                self._page.wait_for_timeout(800)
            except Exception:
                pass
            self.current_url = self._page.url
            self.last_jpeg = self._page.screenshot(type="jpeg", quality=65)
            return self.last_jpeg

    def click(self, x: int, y: int) -> bytes:
        with self._lock:
            self._ensure_page()
            try:
                self._page.mouse.click(x, y)
                self._page.wait_for_timeout(900)
            except Exception:
                pass
            self.current_url = self._page.url
            self.last_jpeg = self._page.screenshot(type="jpeg", quality=65)
            return self.last_jpeg

    def scroll(self, dy: int) -> bytes:
        with self._lock:
            self._ensure_page()
            self._page.mouse.wheel(0, dy)
            self._page.wait_for_timeout(400)
            self.last_jpeg = self._page.screenshot(type="jpeg", quality=65)
            return self.last_jpeg

    def type_text(self, text: str, submit: bool = True) -> bytes:
        with self._lock:
            self._ensure_page()
            self._page.keyboard.type(text, delay=20)
            if submit:
                self._page.keyboard.press("Enter")
                self._page.wait_for_timeout(1000)
            self.current_url = self._page.url
            self.last_jpeg = self._page.screenshot(type="jpeg", quality=65)
            return self.last_jpeg

    def back(self) -> bytes:
        with self._lock:
            self._ensure_page()
            try:
                self._page.go_back(wait_until="domcontentloaded", timeout=10000)
                self._page.wait_for_timeout(500)
            except Exception:
                pass
            self.current_url = self._page.url
            self.last_jpeg = self._page.screenshot(type="jpeg", quality=65)
            return self.last_jpeg


browser_session = BrowserSession()


def normalize_url(raw: str) -> str:
    raw = raw.strip()
    if not raw:
        return "https://en.wikipedia.org"
    if "://" not in raw:
        if "." in raw and " " not in raw:
            return "https://" + raw
        return "https://html.duckduckgo.com/html/?q=" + urllib.parse.quote_plus(raw)
    return raw


def render_shell(title: str, url: str, mode: str, theme: str, body_html: str) -> str:
    bg, fg, lnk, bar = "#ffffff", "#1a1a1a", "#0066cc", "#f2f2f2"
    if theme == "sepia":
        bg, fg, lnk, bar = "#f4ecd8", "#3b2f23", "#7a4e2d", "#e8dec6"
    elif theme == "dark":
        bg, fg, lnk, bar = "#000000", "#cccccc", "#66aaff", "#1a1a1a"

    esc_url = html.escape(url, quote=True)
    esc_title = html.escape(title)
    return f"""<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>{esc_title}</title>
<style>
body {{ margin:0; padding:0; background:{bg}; color:{fg}; font-family:Georgia, serif; font-size:17px; line-height:1.55; }}
.bar {{ background:{bar}; padding:8px; border-bottom:1px solid #999; font-family:-apple-system, sans-serif; font-size:14px; }}
.bar input[type=text] {{ width:58%; padding:6px; font-size:15px; border:1px solid #888; border-radius:4px; }}
.bar button, .bar a.btn {{ padding:6px 10px; font-size:14px; background:#333; color:#fff; border:none; border-radius:4px; text-decoration:none; display:inline-block; margin:2px; }}
.content {{ max-width:760px; margin:0 auto; padding:16px; }}
a {{ color:{lnk}; }}
img {{ max-width:100%; height:auto; }}
</style>
</head>
<body>
<div class="bar">
<form action="/go" method="get" style="margin:0;display:inline;">
  <input type="text" name="url" value="{esc_url}" placeholder="URL ou busca...">
  <select name="mode">
    <option value="read" {"selected" if mode == "read" else ""}>Leitura Limpa</option>
    <option value="visual" {"selected" if mode == "visual" else ""}>Visual (Chrome)</option>
  </select>
  <input type="hidden" name="theme" value="{theme}">
  <button type="submit">Ir</button>
</form>
<a class="btn" href="/read?url={urllib.parse.quote_plus(url)}&theme=light">Claro</a>
<a class="btn" href="/read?url={urllib.parse.quote_plus(url)}&theme=sepia">Sépia</a>
<a class="btn" href="/read?url={urllib.parse.quote_plus(url)}&theme=dark">Noturno</a>
</div>
{body_html}
</body>
</html>"""


@app.get("/", response_class=HTMLResponse)
def home(theme: str = "sepia"):
    links = """
    <div class="content">
      <h2>iPad Mini Web Terminal (TLS 1.3 + Chromium Proxy)</h2>
      <p>Digite qualquer URL acima ou escolha um atalho:</p>
      <ul>
        <li><a href="/read?url=https://pt.wikipedia.org">Wikipedia (Leitura Limpa)</a></li>
        <li><a href="/read?url=https://news.ycombinator.com">Hacker News (Leitura Limpa)</a></li>
        <li><a href="/read?url=https://html.duckduckgo.com/html/">DuckDuckGo Lite</a></li>
        <li><a href="/visual?url=https://github.com">GitHub (Modo Visual Chrome)</a></li>
      </ul>
    </div>
    """
    return render_shell("iPad Web Terminal", "https://pt.wikipedia.org", "read", theme, links)


@app.get("/go")
def go(url: str = "", mode: str = "read", theme: str = "sepia"):
    target = normalize_url(url)
    enc = urllib.parse.quote_plus(target)
    if mode == "visual":
        return RedirectResponse(f"/visual?url={enc}&theme={theme}")
    return RedirectResponse(f"/read?url={enc}&theme={theme}")


@app.get("/read", response_class=HTMLResponse)
def read_mode(url: str = Query(...), theme: str = "sepia"):
    target = normalize_url(url)
    try:
        with httpx.Client(follow_redirects=True, timeout=15.0, headers={"User-Agent": USER_AGENT}) as client:
            resp = client.get(target)
            raw_html = resp.text
            final_url = str(resp.url)
    except Exception as exc:
        err = f"<div class='content'><h3>Erro ao carregar</h3><p>{html.escape(str(exc))}</p></div>"
        return render_shell("Erro", target, "read", theme, err)

    doc = Document(raw_html)
    title = doc.short_title() or final_url
    summary_html = doc.summary(html_partial=True)

    soup = BeautifulSoup(summary_html, "html.parser")
    for tag in soup(["script", "style", "iframe", "noscript", "svg"]):
        tag.decompose()
    for a in soup.find_all("a", href=True):
        abs_url = urllib.parse.urljoin(final_url, a["href"])
        a["href"] = f"/read?url={urllib.parse.quote_plus(abs_url)}&theme={theme}"
    for img in soup.find_all("img", src=True):
        img["src"] = urllib.parse.urljoin(final_url, img["src"])

    body = (
        f"<div class='content'>"
        f"<p><small><a href='/visual?url={urllib.parse.quote_plus(final_url)}&theme={theme}'>[Abrir no Modo Visual Chrome]</a></small></p>"
        f"<h1>{html.escape(title)}</h1>"
        f"{str(soup)}"
        f"</div>"
    )
    return render_shell(title, final_url, "read", theme, body)


@app.get("/visual", response_class=HTMLResponse)
def visual_mode(url: Optional[str] = None, theme: str = "light"):
    if url:
        browser_session.navigate(normalize_url(url))
    return _render_visual_page(theme)


@app.get("/visual/click", response_class=HTMLResponse)
def visual_click(x: int = 0, y: int = 0, theme: str = "light"):
    browser_session.click(x, y)
    return _render_visual_page(theme)


@app.get("/visual/scroll", response_class=HTMLResponse)
def visual_scroll(dy: int = 400, theme: str = "light"):
    browser_session.scroll(dy)
    return _render_visual_page(theme)


@app.get("/visual/back", response_class=HTMLResponse)
def visual_back(theme: str = "light"):
    browser_session.back()
    return _render_visual_page(theme)


@app.post("/visual/type", response_class=HTMLResponse)
def visual_type(text: str = Form(""), theme: str = Form("light")):
    if text:
        browser_session.type_text(text, submit=True)
    return _render_visual_page(theme)


@app.get("/visual/shot.jpg")
def visual_shot(t: Optional[str] = None):
    return Response(content=browser_session.last_jpeg, media_type="image/jpeg")


def _render_visual_page(theme: str) -> str:
    ts = int(time.time() * 1000)
    cur = browser_session.current_url
    controls = f"""
    <div class="bar">
      <a class="btn" href="/visual/back?theme={theme}">◀ Voltar</a>
      <a class="btn" href="/visual/scroll?dy=-450&theme={theme}">▲ Subir</a>
      <a class="btn" href="/visual/scroll?dy=450&theme={theme}">▼ Descer</a>
      <a class="btn" href="/read?url={urllib.parse.quote_plus(cur)}&theme=sepia">Modo Leitura</a>
      <form action="/visual/type" method="post" style="display:inline;margin-left:8px;">
        <input type="text" name="text" placeholder="Digitar no campo focado..." style="width:200px;">
        <input type="hidden" name="theme" value="{theme}">
        <button type="submit">Enviar</button>
      </form>
    </div>
    <form action="/visual/click" method="get" style="margin:0;padding:0;">
      <input type="hidden" name="theme" value="{theme}">
      <input type="image" src="/visual/shot.jpg?t={ts}" width="1024" style="max-width:100%;height:auto;display:block;border:0;">
    </form>
    """
    return render_shell("Visual Chrome", cur, "visual", theme, controls)
