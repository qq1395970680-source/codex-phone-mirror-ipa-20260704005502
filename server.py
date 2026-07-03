from __future__ import annotations

import argparse
import asyncio
import ctypes
import html
import io
import json
import secrets
import socket
import sys
import time
import uuid
from dataclasses import dataclass
from typing import Any

from aiohttp import web
from PIL import Image
import mss
import pyautogui
import pyperclip
import win32con
import win32gui


try:
    ctypes.windll.user32.SetProcessDPIAware()
except Exception:
    pass

pyautogui.FAILSAFE = False
pyautogui.PAUSE = 0


INDEX_HTML = r"""<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover">
  <meta name="apple-mobile-web-app-capable" content="yes">
  <meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
  <meta name="theme-color" content="#0d1117">
  <link rel="manifest" href="/manifest.webmanifest">
  <title>Codex Mirror</title>
  <style>
    :root {
      color-scheme: dark;
      --bg: #0d1117;
      --panel: #151b23;
      --panel-2: #1f2937;
      --line: #2f3b4a;
      --text: #f3f7fb;
      --muted: #9fb0c3;
      --accent: #17bebb;
      --accent-2: #f6c85f;
      --danger: #ff6b6b;
      --bar-h: 228px;
    }

    * { box-sizing: border-box; }
    html, body { height: 100%; margin: 0; overflow: hidden; background: var(--bg); }
    body {
      color: var(--text);
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
      letter-spacing: 0;
      overscroll-behavior: none;
      -webkit-user-select: none;
      user-select: none;
      -webkit-touch-callout: none;
    }

    .app {
      min-height: 100svh;
      display: grid;
      grid-template-rows: 1fr auto;
      padding-top: env(safe-area-inset-top);
      padding-bottom: env(safe-area-inset-bottom);
    }

    .stage {
      min-height: 0;
      display: flex;
      align-items: center;
      justify-content: center;
      background:
        linear-gradient(90deg, rgba(255,255,255,0.035) 1px, transparent 1px),
        linear-gradient(0deg, rgba(255,255,255,0.035) 1px, transparent 1px),
        var(--bg);
      background-size: 22px 22px;
      position: relative;
      overflow: hidden;
    }

    #mirror {
      display: block;
      max-width: 100vw;
      max-height: calc(100svh - var(--bar-h) - env(safe-area-inset-top) - env(safe-area-inset-bottom));
      width: auto;
      height: auto;
      touch-action: none;
      background: #05070a;
      outline: 1px solid rgba(255,255,255,0.12);
    }

    .hud {
      position: absolute;
      top: calc(10px + env(safe-area-inset-top));
      left: 10px;
      right: 10px;
      display: flex;
      gap: 8px;
      align-items: center;
      justify-content: space-between;
      pointer-events: none;
      font-size: 12px;
      color: var(--muted);
    }

    .badge {
      min-width: 0;
      max-width: 78vw;
      overflow: hidden;
      white-space: nowrap;
      text-overflow: ellipsis;
      border: 1px solid rgba(255,255,255,0.12);
      background: rgba(13,17,23,0.82);
      border-radius: 8px;
      padding: 7px 9px;
      backdrop-filter: blur(10px);
    }

    .toolbar {
      height: var(--bar-h);
      background: var(--panel);
      border-top: 1px solid var(--line);
      padding: 10px 10px calc(10px + env(safe-area-inset-bottom));
      display: grid;
      grid-template-rows: 48px 44px 44px 44px;
      gap: 8px;
    }

    .row {
      min-width: 0;
      display: grid;
      grid-template-columns: repeat(5, minmax(0, 1fr));
      gap: 8px;
    }

    .text-row {
      display: grid;
      grid-template-columns: minmax(0, 1fr) 82px;
      gap: 8px;
    }

    textarea {
      width: 100%;
      min-width: 0;
      height: 48px;
      resize: none;
      border: 1px solid var(--line);
      border-radius: 8px;
      background: #0f1621;
      color: var(--text);
      padding: 12px;
      font: 16px/1.2 -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
      outline: none;
      -webkit-user-select: text;
      user-select: text;
    }

    button, input {
      font: 14px/1 -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
      letter-spacing: 0;
    }

    button {
      min-width: 0;
      height: 44px;
      border: 1px solid var(--line);
      border-radius: 8px;
      color: var(--text);
      background: var(--panel-2);
      display: inline-flex;
      align-items: center;
      justify-content: center;
      padding: 0 8px;
      white-space: nowrap;
      touch-action: manipulation;
    }

    button:active { transform: translateY(1px); background: #263244; }
    .primary { background: #0f766e; border-color: #15988e; }
    .warn { color: #1a1300; background: var(--accent-2); border-color: #ffd980; }
    .danger { background: #62242b; border-color: var(--danger); }

    .login {
      position: fixed;
      inset: 0;
      display: none;
      align-items: center;
      justify-content: center;
      padding: 24px;
      background: rgba(5,7,10,0.86);
      z-index: 10;
    }

    .login.active { display: flex; }

    .login-box {
      width: min(420px, 100%);
      border: 1px solid var(--line);
      border-radius: 8px;
      background: var(--panel);
      padding: 18px;
      box-shadow: 0 18px 50px rgba(0,0,0,0.42);
    }

    .login-box h1 { margin: 0 0 8px; font-size: 22px; }
    .login-box p { margin: 0 0 14px; color: var(--muted); line-height: 1.45; }
    .login-form { display: grid; grid-template-columns: minmax(0, 1fr) 92px; gap: 8px; }
    .login-form input {
      min-width: 0;
      height: 44px;
      border: 1px solid var(--line);
      border-radius: 8px;
      padding: 0 12px;
      background: #0f1621;
      color: var(--text);
      outline: none;
    }

    @media (orientation: landscape) {
      :root { --bar-h: 112px; }
      .app { grid-template-columns: 1fr 320px; grid-template-rows: 1fr; }
      .toolbar {
        height: 100svh;
        border-top: 0;
        border-left: 1px solid var(--line);
        grid-template-rows: 48px repeat(3, 44px);
        align-content: end;
      }
      .row { grid-template-columns: repeat(3, minmax(0, 1fr)); }
      #mirror { max-height: calc(100svh - env(safe-area-inset-top) - env(safe-area-inset-bottom)); max-width: calc(100vw - 320px); }
    }
  </style>
</head>
<body>
  <div class="app">
    <main class="stage">
      <img id="mirror" alt="Codex window mirror" draggable="false">
      <div class="hud">
        <div class="badge" id="status">Connecting</div>
        <div class="badge" id="mode">Touch = mouse</div>
      </div>
    </main>
    <section class="toolbar" aria-label="Remote controls">
      <div class="text-row">
        <textarea id="text" autocomplete="off" autocapitalize="none" spellcheck="false" placeholder="Type or paste text for Codex"></textarea>
        <button class="primary" id="sendText">Paste</button>
      </div>
      <div class="row">
        <button data-key="enter">Enter</button>
        <button data-hotkey="ctrl+enter">Ctrl Ent</button>
        <button data-key="backspace">Bksp</button>
        <button data-key="tab">Tab</button>
        <button data-key="esc">Esc</button>
      </div>
      <div class="row">
        <button data-scroll="6">Scr Up</button>
        <button data-scroll="-6">Scr Dn</button>
        <button id="refresh">Refresh</button>
        <button id="install">Install</button>
        <button class="danger" id="clearPin">Lock</button>
      </div>
      <div class="row">
        <button class="primary" data-preset="auto">Auto</button>
        <button data-preset="ultra">Ultra</button>
        <button data-preset="fast">Fast</button>
        <button data-preset="balanced">Bal</button>
        <button data-preset="sharp">Sharp</button>
      </div>
    </section>
  </div>

  <div class="login" id="login">
    <div class="login-box">
      <h1>Codex Mirror</h1>
      <p>Enter the PIN shown in the Windows terminal to control the mirrored Codex window.</p>
      <div class="login-form">
        <input id="pinInput" inputmode="numeric" autocomplete="one-time-code" placeholder="PIN">
        <button class="primary" id="savePin">Open</button>
      </div>
    </div>
  </div>

  <script>
    const mirror = document.getElementById("mirror");
    const statusEl = document.getElementById("status");
    const login = document.getElementById("login");
    const pinInput = document.getElementById("pinInput");
    const textInput = document.getElementById("text");
    const params = new URLSearchParams(location.search);
    let pin = params.get("pin") || localStorage.getItem("codexMirrorPin") || "";
    let pointerActive = false;
    let lastMove = 0;
    let ws = null;
    let wsWanted = false;
    let objectUrl = "";
    let frameCount = 0;
    let lastFrameReport = performance.now();
    let videoPreset = "auto";

    if (params.get("pin")) {
      localStorage.setItem("codexMirrorPin", pin);
      history.replaceState(null, "", "/");
    }

    function showLogin() {
      login.classList.add("active");
      pinInput.value = pin;
      setTimeout(() => pinInput.focus(), 100);
    }

    function hideLogin() {
      login.classList.remove("active");
    }

    function withPin(path) {
      const sep = path.includes("?") ? "&" : "?";
      return path + sep + "pin=" + encodeURIComponent(pin);
    }

    function wsWithPin(path) {
      const proto = location.protocol === "https:" ? "wss:" : "ws:";
      const sep = path.includes("?") ? "&" : "?";
      return proto + "//" + location.host + path + sep + "pin=" + encodeURIComponent(pin);
    }

    function startStream() {
      if (!pin) {
        showLogin();
        return;
      }
      hideLogin();
      wsWanted = true;
      if (ws) {
        wsWanted = false;
        ws.close();
        wsWanted = true;
      }
      startWebSocket();
    }

    function startFallbackStream() {
      wsWanted = false;
      if (ws) {
        ws.close();
        ws = null;
      }
      statusEl.textContent = "Using MJPEG fallback";
      mirror.src = withPin("/stream?ts=" + Date.now());
    }

    function startWebSocket() {
      if (!("WebSocket" in window)) {
        startFallbackStream();
        return;
      }
      statusEl.textContent = "Opening fast stream";
      ws = new WebSocket(wsWithPin("/ws"));
      ws.binaryType = "arraybuffer";

      ws.onopen = () => {
        statusEl.textContent = "Fast stream connected";
        api("videoPreset", {preset: videoPreset});
      };

      ws.onmessage = ev => {
        if (typeof ev.data === "string") {
          try {
            const data = JSON.parse(ev.data);
            if (data.type === "status") {
              statusEl.textContent = data.title + " | " + data.preset + "/" + data.mode + " | " + data.fps + " fps | " + data.max_width + "w";
            }
          } catch (_err) {}
          return;
        }

        const oldUrl = objectUrl;
        objectUrl = URL.createObjectURL(new Blob([ev.data], {type: "image/jpeg"}));
        mirror.onload = () => {
          if (oldUrl) URL.revokeObjectURL(oldUrl);
        };
        mirror.src = objectUrl;
        frameCount += 1;
        const now = performance.now();
        if (now - lastFrameReport > 3000) {
          const actualFps = Math.round(frameCount * 1000 / (now - lastFrameReport));
          document.getElementById("mode").textContent = videoPreset + " | " + actualFps + " fps";
          api("clientStats", {actualFps, visible: !document.hidden});
          frameCount = 0;
          lastFrameReport = now;
        }
      };

      ws.onerror = () => {
        startFallbackStream();
      };

      ws.onclose = () => {
        ws = null;
        if (wsWanted) {
          setTimeout(startWebSocket, 900);
        }
      };
    }

    async function api(type, payload = {}) {
      if (!pin) {
        showLogin();
        return;
      }
      const message = JSON.stringify(Object.assign({type}, payload));
      if (ws && ws.readyState === WebSocket.OPEN) {
        ws.send(message);
        return;
      }
      const res = await fetch("/event", {
        method: "POST",
        headers: {"Content-Type": "application/json"},
        body: JSON.stringify(Object.assign({pin, type}, payload))
      });
      if (res.status === 403) {
        localStorage.removeItem("codexMirrorPin");
        pin = "";
        showLogin();
      }
    }

    function pointFromEvent(ev) {
      const rect = mirror.getBoundingClientRect();
      return {
        x: Math.min(1, Math.max(0, (ev.clientX - rect.left) / rect.width)),
        y: Math.min(1, Math.max(0, (ev.clientY - rect.top) / rect.height))
      };
    }

    mirror.addEventListener("pointerdown", ev => {
      ev.preventDefault();
      pointerActive = true;
      mirror.setPointerCapture(ev.pointerId);
      api("pointerDown", pointFromEvent(ev));
    });

    mirror.addEventListener("pointermove", ev => {
      if (!pointerActive) return;
      ev.preventDefault();
      const now = performance.now();
      if (now - lastMove < 28) return;
      lastMove = now;
      api("pointerMove", pointFromEvent(ev));
    });

    function endPointer(ev) {
      if (!pointerActive) return;
      ev.preventDefault();
      pointerActive = false;
      api("pointerUp", pointFromEvent(ev));
    }

    mirror.addEventListener("pointerup", endPointer);
    mirror.addEventListener("pointercancel", endPointer);
    mirror.addEventListener("contextmenu", ev => ev.preventDefault());

    mirror.addEventListener("wheel", ev => {
      ev.preventDefault();
      api("scroll", {delta: ev.deltaY > 0 ? -5 : 5});
    }, {passive: false});

    document.querySelectorAll("[data-key]").forEach(button => {
      button.addEventListener("click", () => api("key", {key: button.dataset.key}));
    });

    document.querySelectorAll("[data-hotkey]").forEach(button => {
      button.addEventListener("click", () => api("hotkey", {keys: button.dataset.hotkey.split("+")}));
    });

    document.querySelectorAll("[data-scroll]").forEach(button => {
      button.addEventListener("click", () => api("scroll", {delta: Number(button.dataset.scroll)}));
    });

    document.querySelectorAll("[data-preset]").forEach(button => {
      button.addEventListener("click", () => {
        videoPreset = button.dataset.preset;
        document.querySelectorAll("[data-preset]").forEach(other => other.classList.remove("primary"));
        button.classList.add("primary");
        api("videoPreset", {preset: videoPreset});
      });
    });

    document.getElementById("sendText").addEventListener("click", async () => {
      const value = textInput.value;
      if (!value) return;
      await api("text", {text: value});
      textInput.value = "";
    });

    document.getElementById("refresh").addEventListener("click", startStream);
    document.getElementById("install").addEventListener("click", () => {
      location.href = withPin("/install.mobileconfig");
    });
    document.getElementById("clearPin").addEventListener("click", () => {
      localStorage.removeItem("codexMirrorPin");
      pin = "";
      wsWanted = false;
      if (ws) ws.close();
      mirror.removeAttribute("src");
      showLogin();
    });
    document.getElementById("savePin").addEventListener("click", () => {
      pin = pinInput.value.trim();
      localStorage.setItem("codexMirrorPin", pin);
      startStream();
    });
    pinInput.addEventListener("keydown", ev => {
      if (ev.key === "Enter") document.getElementById("savePin").click();
    });

    async function refreshStatus() {
      if (!pin) return;
      try {
        const res = await fetch(withPin("/status"));
        if (!res.ok) throw new Error("status " + res.status);
        const data = await res.json();
        statusEl.textContent = data.title + " | " + data.preset + "/" + data.mode + " | " + data.fps + " fps | " + data.max_width + "w";
      } catch (err) {
        statusEl.textContent = "Waiting for Windows host";
      }
    }

    window.addEventListener("resize", () => setTimeout(refreshStatus, 120));
    setInterval(refreshStatus, 2500);
    startStream();
    refreshStatus();
  </script>
</body>
</html>
"""


@dataclass
class WindowInfo:
    hwnd: int
    title: str
    left: int
    top: int
    right: int
    bottom: int

    @property
    def width(self) -> int:
        return max(1, self.right - self.left)

    @property
    def height(self) -> int:
        return max(1, self.bottom - self.top)


def enum_windows() -> list[WindowInfo]:
    windows: list[WindowInfo] = []

    def callback(hwnd: int, _extra: Any) -> bool:
        if not win32gui.IsWindowVisible(hwnd):
            return True
        title = win32gui.GetWindowText(hwnd).strip()
        if not title:
            return True
        left, top, right, bottom = win32gui.GetWindowRect(hwnd)
        if right - left < 120 or bottom - top < 120:
            return True
        windows.append(WindowInfo(hwnd, title, left, top, right, bottom))
        return True

    win32gui.EnumWindows(callback, None)
    return windows


def find_window(title_hint: str, hwnd: int | None = None) -> WindowInfo:
    if hwnd:
        if not win32gui.IsWindow(hwnd):
            raise RuntimeError(f"Window handle {hwnd} does not exist")
        title = win32gui.GetWindowText(hwnd).strip() or f"hwnd:{hwnd}"
        left, top, right, bottom = win32gui.GetWindowRect(hwnd)
        return WindowInfo(hwnd, title, left, top, right, bottom)

    hint = title_hint.lower().strip()
    windows = enum_windows()
    matches = [w for w in windows if hint and hint in w.title.lower()]
    if matches:
        return max(matches, key=lambda w: w.width * w.height)

    foreground = win32gui.GetForegroundWindow()
    if foreground:
        title = win32gui.GetWindowText(foreground).strip() or "Foreground window"
        left, top, right, bottom = win32gui.GetWindowRect(foreground)
        return WindowInfo(foreground, title, left, top, right, bottom)

    available = ", ".join(w.title for w in windows[:8])
    raise RuntimeError(f"No visible window matched '{title_hint}'. Visible windows: {available}")


def get_lan_ip() -> str:
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        sock.connect(("8.8.8.8", 80))
        return sock.getsockname()[0]
    except OSError:
        return socket.gethostbyname(socket.gethostname())
    finally:
        sock.close()


class MirrorHost:
    def __init__(
        self,
        title: str,
        hwnd: int | None,
        pin: str,
        fps: int,
        quality: int,
        max_width: int,
    ) -> None:
        self.title_hint = title
        self.hwnd = hwnd
        self.pin = pin
        self.fps = max(1, min(30, fps))
        self.quality = max(35, min(92, quality))
        self.max_width = max(320, max_width)
        self.video_mode = "custom"
        self.current_preset = "custom"
        self._auto_quality_step = 1
        self._last_auto_adjust = 0.0
        self._sct = mss.MSS() if hasattr(mss, "MSS") else mss.mss()
        self.last_window = find_window(title, hwnd)

    def check_pin(self, request: web.Request, body: dict[str, Any] | None = None) -> bool:
        query_pin = request.query.get("pin", "")
        header_pin = request.headers.get("X-Codex-Mirror-Pin", "")
        body_pin = "" if body is None else str(body.get("pin", ""))
        return self.pin in {query_pin, header_pin, body_pin}

    def resolve_window(self) -> WindowInfo:
        if self.hwnd and win32gui.IsWindow(self.hwnd):
            self.last_window = find_window(self.title_hint, self.hwnd)
            return self.last_window
        if self.last_window and win32gui.IsWindow(self.last_window.hwnd):
            title = win32gui.GetWindowText(self.last_window.hwnd).strip()
            left, top, right, bottom = win32gui.GetWindowRect(self.last_window.hwnd)
            self.last_window = WindowInfo(self.last_window.hwnd, title or self.last_window.title, left, top, right, bottom)
            return self.last_window
        self.last_window = find_window(self.title_hint)
        return self.last_window

    def focus_window(self, window: WindowInfo) -> None:
        try:
            win32gui.ShowWindow(window.hwnd, win32con.SW_RESTORE)
            win32gui.SetForegroundWindow(window.hwnd)
        except Exception:
            pass

    def capture_jpeg(self) -> tuple[bytes, WindowInfo]:
        window = self.resolve_window()
        monitor = {
            "left": window.left,
            "top": window.top,
            "width": window.width,
            "height": window.height,
        }
        shot = self._sct.grab(monitor)
        image = Image.frombytes("RGB", shot.size, shot.rgb)
        if image.width > self.max_width:
            ratio = self.max_width / float(image.width)
            size = (self.max_width, max(1, int(image.height * ratio)))
            image = image.resize(size, Image.Resampling.BILINEAR)
        out = io.BytesIO()
        image.save(out, "JPEG", quality=self.quality, optimize=False, progressive=False, subsampling=1)
        return out.getvalue(), window

    def status_payload(self) -> dict[str, Any]:
        window = self.resolve_window()
        return {
            "type": "status",
            "title": window.title,
            "hwnd": window.hwnd,
            "width": window.width,
            "height": window.height,
            "fps": self.fps,
            "quality": self.quality,
            "max_width": self.max_width,
            "preset": self.current_preset,
            "mode": self.video_mode,
        }

    def to_screen_point(self, x: float, y: float) -> tuple[int, int, WindowInfo]:
        window = self.resolve_window()
        px = window.left + int(max(0.0, min(1.0, x)) * window.width)
        py = window.top + int(max(0.0, min(1.0, y)) * window.height)
        return px, py, window

    def handle_input(self, event: dict[str, Any]) -> None:
        event_type = str(event.get("type", ""))
        window = self.resolve_window()
        self.focus_window(window)

        if event_type in {"pointerDown", "pointerMove", "pointerUp", "click", "rightClick"}:
            x, y, window = self.to_screen_point(float(event.get("x", 0.5)), float(event.get("y", 0.5)))
            if event_type == "pointerDown":
                pyautogui.moveTo(x, y)
                pyautogui.mouseDown()
            elif event_type == "pointerMove":
                pyautogui.moveTo(x, y)
            elif event_type == "pointerUp":
                pyautogui.moveTo(x, y)
                pyautogui.mouseUp()
            elif event_type == "rightClick":
                pyautogui.rightClick(x, y)
            else:
                pyautogui.click(x, y)
            return

        if event_type == "scroll":
            pyautogui.scroll(int(event.get("delta", 0)))
            return

        if event_type == "key":
            key = normalize_key(str(event.get("key", "")))
            if key:
                pyautogui.press(key)
            return

        if event_type == "hotkey":
            keys = [normalize_key(str(k)) for k in event.get("keys", [])]
            keys = [k for k in keys if k]
            if keys:
                pyautogui.hotkey(*keys)
            return

        if event_type == "text":
            text = str(event.get("text", ""))
            if not text:
                return
            paste_text(text)
            return

        if event_type == "videoPreset":
            self.apply_video_preset(str(event.get("preset", "balanced")))
            return

        if event_type == "clientStats":
            self.handle_client_stats(event)
            return

    def apply_video_preset(self, preset: str) -> None:
        presets = {
            "ultra": {"fps": 12, "quality": 42, "max_width": 760},
            "fast": {"fps": 16, "quality": 50, "max_width": 960},
            "balanced": {"fps": 18, "quality": 58, "max_width": 1152},
            "sharp": {"fps": 14, "quality": 68, "max_width": 1500},
        }
        name = preset.strip().lower()
        if name == "auto":
            self.video_mode = "auto"
            self._auto_quality_step = 1
            name = "fast"
        else:
            self.video_mode = "manual"
        values = presets.get(name)
        if not values:
            return
        self.fps = values["fps"]
        self.quality = values["quality"]
        self.max_width = values["max_width"]
        self.current_preset = name

    def handle_client_stats(self, event: dict[str, Any]) -> None:
        if self.video_mode != "auto":
            return
        if not bool(event.get("visible", True)):
            return
        now = time.monotonic()
        if now - self._last_auto_adjust < 6.0:
            return
        try:
            actual_fps = float(event.get("actualFps", self.fps))
        except (TypeError, ValueError):
            return

        target = max(1, self.fps)
        if actual_fps < target * 0.58 and self._auto_quality_step > 0:
            self._auto_quality_step -= 1
            self.apply_video_preset("ultra" if self._auto_quality_step == 0 else "fast")
            self.video_mode = "auto"
            self._last_auto_adjust = now
        elif actual_fps > target * 0.88 and self._auto_quality_step < 2:
            self._auto_quality_step += 1
            self.apply_video_preset("balanced" if self._auto_quality_step == 2 else "fast")
            self.video_mode = "auto"
            self._last_auto_adjust = now


def normalize_key(key: str) -> str:
    aliases = {
        "esc": "escape",
        "return": "enter",
        "ctrl": "ctrl",
        "control": "ctrl",
        "cmd": "win",
        "command": "win",
        "option": "alt",
    }
    key = key.strip().lower()
    return aliases.get(key, key)


def paste_text(text: str) -> None:
    try:
        old_clipboard = pyperclip.paste()
    except Exception:
        old_clipboard = None
    pyperclip.copy(text)
    time.sleep(0.04)
    pyautogui.hotkey("ctrl", "v")
    time.sleep(0.08)
    if old_clipboard is not None:
        try:
            pyperclip.copy(old_clipboard)
        except Exception:
            pass


def make_mobileconfig(display_name: str, url: str) -> str:
    payload_uuid = str(uuid.uuid4()).upper()
    webclip_uuid = str(uuid.uuid4()).upper()
    safe_name = html.escape(display_name)
    safe_url = html.escape(url)
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>PayloadContent</key>
  <array>
    <dict>
      <key>FullScreen</key>
      <true/>
      <key>IsRemovable</key>
      <true/>
      <key>Label</key>
      <string>{safe_name}</string>
      <key>PayloadDescription</key>
      <string>Home screen shortcut for the local Codex mirror.</string>
      <key>PayloadDisplayName</key>
      <string>{safe_name}</string>
      <key>PayloadIdentifier</key>
      <string>local.codex.mirror.webclip</string>
      <key>PayloadType</key>
      <string>com.apple.webClip.managed</string>
      <key>PayloadUUID</key>
      <string>{webclip_uuid}</string>
      <key>PayloadVersion</key>
      <integer>1</integer>
      <key>Precomposed</key>
      <true/>
      <key>URL</key>
      <string>{safe_url}</string>
    </dict>
  </array>
  <key>PayloadDescription</key>
  <string>Installs a removable Codex Mirror web app icon.</string>
  <key>PayloadDisplayName</key>
  <string>{safe_name}</string>
  <key>PayloadIdentifier</key>
  <string>local.codex.mirror.profile</string>
  <key>PayloadRemovalDisallowed</key>
  <false/>
  <key>PayloadType</key>
  <string>Configuration</string>
  <key>PayloadUUID</key>
  <string>{payload_uuid}</string>
  <key>PayloadVersion</key>
  <integer>1</integer>
</dict>
</plist>
"""


def external_base_url(request: web.Request, public_url: str | None = None) -> str:
    if public_url:
        return public_url.rstrip("/")
    scheme = request.headers.get("X-Forwarded-Proto", request.scheme).split(",")[0].strip()
    host = request.headers.get("X-Forwarded-Host", request.host).split(",")[0].strip()
    return f"{scheme}://{host}"


def create_app(host: MirrorHost, public_url: str | None = None) -> web.Application:
    app = web.Application(client_max_size=1024 * 1024)

    async def index(_: web.Request) -> web.Response:
        return web.Response(text=INDEX_HTML, content_type="text/html")

    async def manifest(_: web.Request) -> web.Response:
        return web.json_response(
            {
                "name": "Codex Mirror",
                "short_name": "Codex",
                "start_url": "/",
                "display": "fullscreen",
                "background_color": "#0d1117",
                "theme_color": "#0d1117",
            }
        )

    async def status(request: web.Request) -> web.Response:
        if not host.check_pin(request):
            return web.Response(status=403, text="Bad PIN")
        payload = host.status_payload()
        payload.pop("type", None)
        return web.json_response(payload)

    async def websocket(request: web.Request) -> web.WebSocketResponse:
        if not host.check_pin(request):
            raise web.HTTPForbidden(text="Bad PIN")

        ws = web.WebSocketResponse(heartbeat=20, max_msg_size=1024 * 1024)
        await ws.prepare(request)

        async def receive_events() -> None:
            async for msg in ws:
                if msg.type == web.WSMsgType.TEXT:
                    try:
                        body = json.loads(msg.data)
                    except json.JSONDecodeError:
                        continue
                    try:
                        await asyncio.to_thread(host.handle_input, body)
                    except Exception as exc:
                        await ws.send_str(json.dumps({"type": "error", "message": str(exc)}))
                elif msg.type in {web.WSMsgType.ERROR, web.WSMsgType.CLOSE, web.WSMsgType.CLOSED}:
                    break

        receiver = asyncio.create_task(receive_events())
        delay = 1.0 / host.fps
        last_status = 0.0
        try:
            while not ws.closed:
                now = time.monotonic()
                if now - last_status > 2.5:
                    await ws.send_str(json.dumps(host.status_payload()))
                    last_status = now
                frame, _window = await asyncio.to_thread(host.capture_jpeg)
                await ws.send_bytes(frame)
                await asyncio.sleep(delay)
        except (asyncio.CancelledError, ConnectionResetError, BrokenPipeError):
            pass
        finally:
            receiver.cancel()
            try:
                await receiver
            except asyncio.CancelledError:
                pass
        return ws

    async def stream(request: web.Request) -> web.StreamResponse:
        if not host.check_pin(request):
            return web.Response(status=403, text="Bad PIN")
        response = web.StreamResponse(
            status=200,
            reason="OK",
            headers={
                "Content-Type": "multipart/x-mixed-replace; boundary=frame",
                "Cache-Control": "no-store, no-cache, must-revalidate, max-age=0",
                "Pragma": "no-cache",
            },
        )
        await response.prepare(request)
        delay = 1.0 / host.fps
        while True:
            try:
                frame, _window = host.capture_jpeg()
                await response.write(
                    b"--frame\r\n"
                    b"Content-Type: image/jpeg\r\n"
                    + f"Content-Length: {len(frame)}\r\n\r\n".encode("ascii")
                    + frame
                    + b"\r\n"
                )
                await asyncio.sleep(delay)
            except (asyncio.CancelledError, ConnectionResetError, BrokenPipeError):
                break
            except Exception as exc:
                message = f"Mirror error: {exc}".encode("utf-8", "replace")
                await response.write(b"--frame\r\nContent-Type: text/plain\r\n\r\n" + message + b"\r\n")
                await asyncio.sleep(1.0)
        return response

    async def event(request: web.Request) -> web.Response:
        try:
            body = await request.json()
        except json.JSONDecodeError:
            return web.Response(status=400, text="Invalid JSON")
        if not host.check_pin(request, body):
            return web.Response(status=403, text="Bad PIN")
        try:
            await asyncio.to_thread(host.handle_input, body)
        except Exception as exc:
            return web.json_response({"ok": False, "error": str(exc)}, status=500)
        return web.json_response({"ok": True})

    async def mobileconfig(request: web.Request) -> web.Response:
        if not host.check_pin(request):
            return web.Response(status=403, text="Bad PIN")
        url = f"{external_base_url(request, public_url)}/?pin={host.pin}"
        body = make_mobileconfig("Codex Mirror", url)
        return web.Response(
            text=body,
            content_type="application/x-apple-aspen-config",
            headers={"Content-Disposition": 'attachment; filename="CodexMirror.mobileconfig"'},
        )

    app.router.add_get("/", index)
    app.router.add_get("/manifest.webmanifest", manifest)
    app.router.add_get("/status", status)
    app.router.add_get("/ws", websocket)
    app.router.add_get("/stream", stream)
    app.router.add_post("/event", event)
    app.router.add_get("/install.mobileconfig", mobileconfig)
    return app


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Mirror and control a Windows Codex window from a phone browser.")
    parser.add_argument("--host", default="0.0.0.0", help="Bind address. Use 0.0.0.0 for LAN access.")
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--title", default="Codex", help="Visible window title substring to mirror.")
    parser.add_argument("--hwnd", type=lambda x: int(x, 0), default=None, help="Specific Windows HWND to mirror.")
    parser.add_argument("--pin", default=None, help="PIN required by the phone client. Random by default.")
    parser.add_argument("--short-pin", action="store_true", help="Generate a 6 digit PIN instead of a long remote token.")
    parser.add_argument("--pin-bytes", type=int, default=18, help="Random bytes used for the default token.")
    parser.add_argument("--fps", type=int, default=18)
    parser.add_argument("--quality", type=int, default=58)
    parser.add_argument("--max-width", type=int, default=1152)
    parser.add_argument("--public-url", default=None, help="External base URL used for generated install links.")
    return parser.parse_args()


def generate_pin(args: argparse.Namespace) -> str:
    if args.pin:
        return args.pin
    if args.short_pin:
        return f"{secrets.randbelow(900000) + 100000}"
    return secrets.token_urlsafe(max(12, args.pin_bytes)).rstrip("=")


def main() -> None:
    args = parse_args()
    pin = generate_pin(args)
    host = MirrorHost(args.title, args.hwnd, pin, args.fps, args.quality, args.max_width)
    app = create_app(host, args.public_url)
    lan_ip = get_lan_ip()
    local_url = f"http://127.0.0.1:{args.port}/?pin={pin}"
    phone_url = f"http://{lan_ip}:{args.port}/?pin={pin}"
    public_url = f"{args.public_url.rstrip('/')}/?pin={pin}" if args.public_url else None
    profile_url = f"http://{lan_ip}:{args.port}/install.mobileconfig?pin={pin}"
    public_profile_url = f"{args.public_url.rstrip('/')}/install.mobileconfig?pin={pin}" if args.public_url else None

    print("", flush=True)
    print("Codex Mirror is running.", flush=True)
    print(f"Target: {host.last_window.title} ({host.last_window.width}x{host.last_window.height}, hwnd={host.last_window.hwnd})", flush=True)
    print(f"TOKEN: {pin}", flush=True)
    print(f"PC URL: {local_url}", flush=True)
    print(f"iPhone URL: {phone_url}", flush=True)
    print(f"Install icon: {profile_url}", flush=True)
    if public_url:
        print(f"Remote URL: {public_url}", flush=True)
        print(f"Remote install icon: {public_profile_url}", flush=True)
    print("Keep this window open. Do not expose this port to the public internet.", flush=True)
    print("", flush=True)

    web.run_app(app, host=args.host, port=args.port, print=None)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
