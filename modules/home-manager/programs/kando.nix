{
  lib,
  pkgs,
  ...
}:
let
  defaultConfig = pkgs.writeText "kando-config.json" (
    builtins.toJSON {
      version = pkgs.kando.version;
      menuTheme = "ubuntu-yaru";
      darkMenuTheme = "ubuntu-yaru";
      enableSelectionWedges = true;
      fadeInDuration = 110;
      fadeOutDuration = 120;
      settingsWindowColorScheme = "system";
    }
  );

  mkSubmenu = name: icon: quickSelectKey: children: {
    inherit name icon children;
    type = "submenu";
    iconTheme = "material-symbols-rounded";
    openWorkflow = {
      inherit quickSelectKey;
      actions = [ ];
    };
    activateWorkflow = {
      quickSelectKey = "Backspace";
      actions = [
        {
          type = "close-submenu";
        }
      ];
    };
  };

  mkCmdButton = name: icon: quickSelectKey: command: {
    inherit name icon;
    type = "button";
    iconTheme = "material-symbols-rounded";
    selectWorkflow = {
      inherit quickSelectKey;
      actions = [
        {
          type = "execute-command";
          inherit command;
          detached = true;
          isolated = false;
        }
        {
          type = "close-menu";
        }
      ];
    };
  };

  mkDynamicButton = name: icon: quickSelectKey: mode: {
    inherit name icon;
    type = "button";
    iconTheme = "material-symbols-rounded";
    selectWorkflow = {
      inherit quickSelectKey;
      actions = [
        {
          type = "close-menu";
        }
        {
          type = "execute-command";
          command = "kando-dynamic-menu " + mode;
          detached = true;
          isolated = false;
        }
      ];
    };
  };

  mkHotkeyButton = name: icon: quickSelectKey: hotkey: {
    inherit name icon;
    type = "button";
    iconTheme = "material-symbols-rounded";
    selectWorkflow = {
      inherit quickSelectKey;
      actions = [
        {
          type = "close-menu";
        }
        {
          type = "simulate-hotkey";
          inherit hotkey;
        }
      ];
    };
  };

  kandoDynamicMenu = pkgs.writeScriptBin "kando-dynamic-menu" ''
    #!${pkgs.nodejs_22}/bin/node
    'use strict';

    const fs = require('fs');
    const path = require('path');
    const os = require('os');
    const { execFileSync, spawn } = require('child_process');

    const START_MS = Date.now();
    const HOME = os.homedir();
    const USER = os.userInfo().username;
    const GDBUS = '${pkgs.glib}/bin/gdbus';
    const GTK_LAUNCH = '${pkgs.gtk3}/bin/gtk-launch';
    const WL_COPY = '${pkgs.wl-clipboard}/bin/wl-copy';
    const WL_PASTE = '${pkgs.wl-clipboard}/bin/wl-paste';
    const NOTIFY_SEND = '${pkgs.libnotify}/bin/notify-send';
    const XDG_OPEN = '${pkgs.xdg-utils}/bin/xdg-open';

    function truncate(str, max) {
      const s = String(str || "").replace(/\s+/g, ' ').trim();
      if (s.length <= max) return s;
      return s.slice(0, Math.max(1, max - 1)) + '…';
    }

    function shellQuote(str) {
      return "'" + String(str).replace(/'/g, "'\"'\"'") + "'";
    }

    function decodeXml(str) {
      return String(str || "")
        .replace(/&amp;/g, '&')
        .replace(/&apos;/g, "'")
        .replace(/&quot;/g, '"')
        .replace(/&lt;/g, '<')
        .replace(/&gt;/g, '>');
    }

    function uniqueExistingDirs(dirs) {
      const seen = new Set();
      const out = [];
      for (const d of dirs) {
        if (!d || seen.has(d)) continue;
        seen.add(d);
        try {
          if (fs.statSync(d).isDirectory()) out.push(d);
        } catch {}
      }
      return out;
    }

    const XDG_DATA_DIRS = (process.env.XDG_DATA_DIRS || "")
      .split(':')
      .filter(Boolean);

    function getAppDirs() {
      return uniqueExistingDirs([
        path.join(HOME, '.local/share/applications'),
        path.join('/etc/profiles/per-user', USER, 'share/applications'),
        path.join(HOME, '.nix-profile/share/applications'),
        '/run/current-system/sw/share/applications',
        ...XDG_DATA_DIRS.map((d) => path.join(d, 'applications')),
      ]);
    }

    function getIconDirs() {
      return uniqueExistingDirs([
        path.join(HOME, '.local/share/icons'),
        path.join(HOME, '.local/share/pixmaps'),
        path.join(HOME, '.icons'),
        path.join('/etc/profiles/per-user', USER, 'share/icons'),
        path.join('/etc/profiles/per-user', USER, 'share/pixmaps'),
        path.join(HOME, '.nix-profile/share/icons'),
        path.join(HOME, '.nix-profile/share/pixmaps'),
        '/run/current-system/sw/share/icons',
        '/run/current-system/sw/share/pixmaps',
        ...XDG_DATA_DIRS.flatMap((d) => [path.join(d, 'icons'), path.join(d, 'pixmaps')]),
      ]);
    }

    let desktopCache = null;
    function loadDesktopEntries() {
      if (desktopCache) return desktopCache;
      const byId = new Map();
      const byWmClass = new Map();

      for (const dir of getAppDirs()) {
        let files;
        try {
          files = fs.readdirSync(dir);
        } catch {
          continue;
        }
        for (const file of files) {
          if (!file.endsWith('.desktop') || byId.has(file)) continue;
          const fullPath = path.join(dir, file);
          let content;
          try {
            content = fs.readFileSync(fullPath, 'utf8');
          } catch {
            continue;
          }
          let inMain = false;
          let name = "";
          let icon = "";
          let wmClass = "";
          let noDisplay = false;
          let hidden = false;
          for (const rawLine of content.split(/\r?\n/)) {
            const line = rawLine.trim();
            if (!line || line.startsWith('#')) continue;
            if (line.startsWith('[')) {
              inMain = line === '[Desktop Entry]';
              continue;
            }
            if (!inMain) continue;
            const eq = line.indexOf('=');
            if (eq < 0) continue;
            const key = line.slice(0, eq).trim();
            const val = line.slice(eq + 1).trim();
            if (key === 'Name' && !name) name = val;
            else if (key === 'Icon') icon = val;
            else if (key === 'StartupWMClass') wmClass = val;
            else if (key === 'NoDisplay') noDisplay = val === 'true';
            else if (key === 'Hidden') hidden = val === 'true';
          }
          const entry = {
            id: file,
            name: name || file.replace(/\.desktop$/, ""),
            icon,
            wmClass,
            noDisplay,
            hidden,
          };
          byId.set(file, entry);
          if (wmClass && !byWmClass.has(wmClass.toLowerCase())) {
            byWmClass.set(wmClass.toLowerCase(), entry);
          }
          const stem = file.replace(/\.desktop$/, "").toLowerCase();
          if (!byWmClass.has(stem)) {
            byWmClass.set(stem, entry);
          }
        }
      }
      desktopCache = { byId, byWmClass };
      return desktopCache;
    }

    function encodeIconFile(filePath) {
      try {
        const ext = path.extname(filePath).toLowerCase();
        const mime = ext === '.svg' ? 'image/svg+xml' : ext === '.png' ? 'image/png' : "";
        if (!mime) return null;
        const b64 = fs.readFileSync(filePath).toString('base64');
        return { icon: 'data:' + mime + ';base64,' + b64, iconTheme: 'base64' };
      } catch {
        return null;
      }
    }

    const iconMemo = new Map();
    function resolveIcon(iconName, fallbackSymbol) {
      const cacheKey = iconName || "";
      if (iconMemo.has(cacheKey)) return iconMemo.get(cacheKey);
      const fallback = { icon: fallbackSymbol, iconTheme: 'material-symbols-rounded' };
      if (!iconName) {
        iconMemo.set(cacheKey, fallback);
        return fallback;
      }
      if (path.isAbsolute(iconName)) {
        const encoded = encodeIconFile(iconName);
        const res = encoded || fallback;
        iconMemo.set(cacheKey, res);
        return res;
      }

      const dirs = getIconDirs();
      const themes = ['Yaru-dark', 'Yaru', 'hicolor', 'Adwaita', 'Papirus-Dark'];
      const subdirs = [
        'scalable/apps',
        'scalable/places',
        'scalable/mimetypes',
        '256x256/apps',
        '128x128/apps',
        '512x512/apps',
        '1024x1024/apps',
        '96x96/apps',
        '64x64/apps',
        '48x48/apps',
        '32x32/apps',
      ];
      const names = [iconName, iconName + '-symbolic'];

      for (const theme of themes) {
        for (const sub of subdirs) {
          for (const dir of dirs) {
            for (const candidateName of names) {
              for (const ext of ['.svg', '.png']) {
                const candidate = path.join(dir, theme, sub, candidateName + ext);
                if (fs.existsSync(candidate)) {
                  const encoded = encodeIconFile(candidate);
                  if (encoded) {
                    iconMemo.set(cacheKey, encoded);
                    return encoded;
                  }
                }
              }
            }
          }
        }
      }

      for (const dir of dirs) {
        for (const ext of ['.svg', '.png']) {
          const candidate = path.join(dir, iconName + ext);
          if (fs.existsSync(candidate)) {
            const encoded = encodeIconFile(candidate);
            if (encoded) {
              iconMemo.set(cacheKey, encoded);
              return encoded;
            }
          }
        }
      }

      iconMemo.set(cacheKey, fallback);
      return fallback;
    }

    function sendCustomMenu(root) {
      let port;
      try {
        const infoPath = path.join(HOME, '.config/kando/ipc-info.json');
        const info = JSON.parse(fs.readFileSync(infoPath, 'utf8'));
        port = info.port;
      } catch (err) {
        console.error('Failed to read Kando ipc-info.json:', err);
        process.exit(1);
      }

      const elapsed = Date.now() - START_MS;
      const waitMs = Math.max(0, 160 - elapsed);

      setTimeout(() => {
        const ws = new WebSocket('ws://127.0.0.1:' + port);
        const failSafe = setTimeout(() => process.exit(0), 2000);
        ws.addEventListener('open', () => {
          ws.send(JSON.stringify({ type: 'show-custom-menu', menu: root }));
          setTimeout(() => {
            try {
              ws.close();
            } catch {}
            clearTimeout(failSafe);
            process.exit(0);
          }, 80);
        });
        ws.addEventListener('error', () => {
          clearTimeout(failSafe);
          process.exit(1);
        });
      }, waitMs);
    }

    function makeCloseAction() {
      return { type: 'close-menu' };
    }

    function makeCmdButton(name, iconObj, command) {
      return {
        type: 'button',
        name,
        icon: iconObj.icon,
        iconTheme: iconObj.iconTheme,
        selectWorkflow: {
          actions: [
            { type: 'execute-command', command, detached: true, isolated: false },
            makeCloseAction(),
          ],
        },
      };
    }

    function makeHotkeyButton(name, iconName, hotkey) {
      return {
        type: 'button',
        name,
        icon: iconName,
        iconTheme: 'material-symbols-rounded',
        selectWorkflow: {
          actions: [makeCloseAction(), { type: 'simulate-hotkey', hotkey }],
        },
      };
    }

    function makeRoot(name, iconName, children) {
      return {
        type: 'root',
        name,
        icon: iconName,
        iconTheme: 'material-symbols-rounded',
        activateWorkflow: {
          quickSelectKey: 'Backspace',
          actions: [makeCloseAction()],
        },
        children,
      };
    }

    function buildRecentApps() {
      const { byId } = loadDesktopEntries();
      const skipIds = new Set(['kando.desktop', 'com.github.amezin.ddterm.desktop']);
      const items = [];
      const seen = new Set();

      const statePath = path.join(HOME, '.local/share/gnome-shell/application_state');
      try {
        const xml = fs.readFileSync(statePath, 'utf8');
        const records = [];
        const re = /<application\s+[^>]*id="([^"]+)"[^>]*>/g;
        let m;
        while ((m = re.exec(xml)) !== null) {
          const tag = m[0];
          const id = decodeXml(m[1]);
          const scoreMatch = /score="([^"]+)"/.exec(tag);
          const seenMatch = /last-seen="([^"]+)"/.exec(tag);
          records.push({
            id,
            score: scoreMatch ? Number(scoreMatch[1]) || 0 : 0,
            lastSeen: seenMatch ? Number(seenMatch[1]) || 0 : 0,
          });
        }
        records.sort((a, b) => b.lastSeen - a.lastSeen || b.score - a.score);

        for (const rec of records) {
          if (seen.has(rec.id) || skipIds.has(rec.id)) continue;
          const entry = byId.get(rec.id);
          if (!entry || entry.noDisplay || entry.hidden) continue;
          seen.add(rec.id);
          const iconObj = resolveIcon(entry.icon, 'apps');
          items.push(
            makeCmdButton(
              truncate(entry.name, 22),
              iconObj,
              GTK_LAUNCH + ' ' + shellQuote(entry.id)
            )
          );
          if (items.length >= 8) break;
        }
      } catch {}

      if (items.length === 0) {
        const fallbacks = [
          { name: 'Zen Browser', id: 'zen-beta.desktop', cmd: 'zen-beta', sym: 'globe' },
          { name: 'Terminal', id: 'org.gnome.Console.desktop', cmd: 'kgx', sym: 'terminal' },
          { name: 'Files', id: 'org.gnome.Nautilus.desktop', cmd: XDG_OPEN + ' ~', sym: 'folder' },
          { name: 'VS Code', id: 'code.desktop', cmd: 'code', sym: 'code' },
          { name: 'Spotify', id: 'spotify.desktop', cmd: 'spotify', sym: 'music_note' },
          { name: 'Discord', id: 'discord.desktop', cmd: 'discord', sym: 'chat' },
          {
            name: 'Settings',
            id: 'org.gnome.Settings.desktop',
            cmd: 'gnome-control-center',
            sym: 'settings',
          },
        ];
        for (const fb of fallbacks) {
          const entry = byId.get(fb.id);
          const iconObj = resolveIcon(entry ? entry.icon : "", fb.sym);
          items.push(makeCmdButton(fb.name, iconObj, fb.cmd));
        }
      }

      return makeRoot('Recent Apps', 'history', items);
    }

    function parseGVariantTuples(output) {
      const tuples = [];
      let i = 0;
      const n = output.length;
      function readQuoted() {
        i++;
        let out = "";
        while (i < n) {
          const ch = output[i++];
          if (ch === "\\") {
            if (i < n) {
              const esc = output[i++];
              if (esc === 'n') out += '\n';
              else if (esc === 't') out += '\t';
              else out += esc;
            }
          } else if (ch === "'") {
            return out;
          } else {
            out += ch;
          }
        }
        return out;
      }

      while (i < n) {
        if (output[i] === '(') {
          i++;
          while (i < n && /\s/.test(output[i])) i++;
          if (output[i] !== "'") continue;
          const title = readQuoted();
          while (i < n && output[i] !== "'") i++;
          if (i >= n) break;
          const wmClass = readQuoted();
          tuples.push({ title, wmClass });
        } else {
          i++;
        }
      }
      return tuples;
    }

    function buildOpenWindows() {
      const { byWmClass } = loadDesktopEntries();
      let windows = [];
      try {
        const out = execFileSync(
          GDBUS,
          [
            'call',
            '--session',
            '--dest',
            'org.gnome.Shell',
            '--object-path',
            '/org/gnome/shell/extensions/KandoIntegration',
            '--method',
            'org.gnome.Shell.Extensions.KandoIntegration.GetOpenWindows',
          ],
          { encoding: 'utf8', timeout: 2000 }
        );
        windows = parseGVariantTuples(out).filter(
          (w) => w.title !== 'Kando Menu' && w.wmClass !== 'menu.kando.Kando'
        );
      } catch {}

      const items = windows.slice(0, 8).map((win) => {
        const entry =
          byWmClass.get(win.wmClass.toLowerCase()) ||
          byWmClass.get(win.wmClass.replace(/\.desktop$/i, "").toLowerCase());
        const iconObj = resolveIcon(entry ? entry.icon : win.wmClass, 'web_asset');
        return {
          type: 'button',
          name: truncate(win.title || win.wmClass, 28),
          icon: iconObj.icon,
          iconTheme: iconObj.iconTheme,
          selectWorkflow: {
            actions: [
              makeCloseAction(),
              {
                type: 'focus-window',
                windowName: win.title,
                appName: win.wmClass,
              },
            ],
          },
        };
      });

      if (items.length === 0) {
        items.push(makeHotkeyButton('Overview', 'dashboard', 'MetaLeft'));
        items.push({
          type: 'button',
          name: 'Recent Apps',
          icon: 'history',
          iconTheme: 'material-symbols-rounded',
          selectWorkflow: {
            actions: [
              makeCloseAction(),
              {
                type: 'execute-command',
                command: 'kando-dynamic-menu recent-apps',
                detached: true,
                isolated: false,
              },
            ],
          },
        });
      }

      return makeRoot('Open Windows', 'select_window', items);
    }

    function pickClipboardIcon(text) {
      const t = text.trim();
      if (/^https?:\/\//i.test(t)) return 'link';
      if (/^(\/|~\/|sudo |nix |git )/i.test(t)) return 'terminal';
      if (t.includes('{') || t.includes('=>') || t.includes('function ')) return 'code';
      return 'content_paste';
    }

    function buildClipboard() {
      const regPath = path.join(HOME, '.cache/clipboard-indicator@tudmotu.com/registry.txt');
      const snippets = [];
      const seen = new Set();

      try {
        const raw = fs.readFileSync(regPath, 'utf8');
        const entries = JSON.parse(raw);
        if (Array.isArray(entries)) {
          for (let i = entries.length - 1; i >= 0; i--) {
            const e = entries[i];
            if (!e || typeof e.contents !== 'string') continue;
            if (e.mimetype && !String(e.mimetype).startsWith('text/')) continue;
            const norm = e.contents.trim();
            if (!norm || seen.has(norm)) continue;
            seen.add(norm);
            snippets.push(e.contents);
            if (snippets.length >= 6) break;
          }
        }
      } catch {}

      if (snippets.length === 0) {
        try {
          const current = execFileSync(WL_PASTE, ['--no-newline'], {
            encoding: 'utf8',
            timeout: 1000,
            stdio: ['ignore', 'pipe', 'ignore'],
          });
          if (current && current.trim()) snippets.push(current);
        } catch {}
      }

      const items = snippets.map((text) => ({
        type: 'button',
        name: truncate(text, 26),
        icon: pickClipboardIcon(text),
        iconTheme: 'material-symbols-rounded',
        selectWorkflow: {
          actions: [
            { type: 'set-clipboard', text },
            makeCloseAction(),
            { type: 'simulate-hotkey', hotkey: 'ControlLeft+KeyV' },
          ],
        },
      }));

      items.push(makeHotkeyButton('Copy', 'content_copy', 'ControlLeft+KeyC'));
      items.push(makeHotkeyButton('Paste', 'content_paste_go', 'ControlLeft+KeyV'));

      return makeRoot('Clipboard', 'assignment', items);
    }

    function pickFileIcon(filePath) {
      const ext = path.extname(filePath).toLowerCase();
      if (['.png', '.jpg', '.jpeg', '.webp', '.gif', '.svg'].includes(ext)) return 'image';
      if (['.mp4', '.mkv', '.webm', '.mov', '.avi'].includes(ext)) return 'movie';
      if (['.mp3', '.flac', '.wav', '.ogg', '.m4a'].includes(ext)) return 'music_note';
      if (ext === '.pdf') return 'picture_as_pdf';
      if (['.zip', '.tar', '.gz', '.xz', '.zst', '.7z'].includes(ext)) return 'folder_zip';
      if (
        ['.nix', '.js', '.ts', '.py', '.rs', '.go', '.c', '.h', '.json', '.sh', '.css'].includes(ext)
      ) {
        return 'code';
      }
      if (['.md', '.txt', '.doc', '.docx', '.odt'].includes(ext)) return 'description';
      return 'draft';
    }

    function buildRecentFiles() {
      const candidates = new Map();

      function considerFile(filePath, hintMs) {
        if (!filePath || candidates.has(filePath)) return;
        try {
          const st = fs.statSync(filePath);
          if (!st.isFile()) return;
          candidates.set(filePath, Math.max(st.mtimeMs || 0, hintMs || 0));
        } catch {}
      }

      const xbelPath = path.join(HOME, '.local/share/recently-used.xbel');
      try {
        const xml = fs.readFileSync(xbelPath, 'utf8');
        const re = /<bookmark\s+[^>]*href="file:\/\/([^"]+)"[^>]*>/g;
        let m;
        while ((m = re.exec(xml)) !== null) {
          const tag = m[0];
          const modMatch = /modified="([^"]+)"/.exec(tag);
          let ms = 0;
          if (modMatch) {
            const parsed = Date.parse(modMatch[1]);
            if (!Number.isNaN(parsed)) ms = parsed;
          }
          try {
            const p = decodeURIComponent(decodeXml(m[1]));
            considerFile(p, ms);
          } catch {}
        }
      } catch {}

      for (const dir of [path.join(HOME, 'Downloads'), path.join(HOME, 'Documents')]) {
        try {
          for (const name of fs.readdirSync(dir)) {
            if (name.startsWith('.')) continue;
            considerFile(path.join(dir, name), 0);
          }
        } catch {}
      }

      const sorted = [...candidates.entries()]
        .sort((a, b) => b[1] - a[1])
        .slice(0, 7)
        .map(([filePath]) => {
          const label = truncate(path.basename(filePath), 26);
          const sym = pickFileIcon(filePath);
          return makeCmdButton(
            label,
            { icon: sym, iconTheme: 'material-symbols-rounded' },
            XDG_OPEN + ' ' + shellQuote(filePath)
          );
        });

      sorted.push(
        makeCmdButton(
          'Open Downloads',
          { icon: 'download', iconTheme: 'material-symbols-rounded' },
          XDG_OPEN + ' ' + shellQuote(path.join(HOME, 'Downloads'))
        )
      );

      return makeRoot('Recent Files', 'folder_open', sorted);
    }

    function runColorPicker() {
      let out = "";
      try {
        out = execFileSync(
          GDBUS,
          [
            'call',
            '--session',
            '--dest',
            'org.gnome.Shell.Screenshot',
            '--object-path',
            '/org/gnome/Shell/Screenshot',
            '--method',
            'org.gnome.Shell.Screenshot.PickColor',
          ],
          { encoding: 'utf8', timeout: 30000 }
        );
      } catch {
        process.exit(0);
      }

      const m = /<\(\s*([0-9.eE+-]+)\s*,\s*([0-9.eE+-]+)\s*,\s*([0-9.eE+-]+)\s*\)>/.exec(out);
      if (!m) process.exit(0);

      const toHex = (v) =>
        Math.max(0, Math.min(255, Math.round(Number(v) * 255)))
          .toString(16)
          .padStart(2, '0')
          .toUpperCase();
      const hex = '#' + toHex(m[1]) + toHex(m[2]) + toHex(m[3]);

      try {
        const child = spawn(WL_COPY, [hex], { detached: true, stdio: 'ignore' });
        child.unref();
      } catch {}

      try {
        execFileSync(
          NOTIFY_SEND,
          [
            '-a',
            'Color Picker',
            '-i',
            'color-select-symbolic',
            'Copied ' + hex,
            'Color copied to clipboard',
          ],
          { stdio: 'ignore', timeout: 2000 }
        );
      } catch {}
      process.exit(0);
    }

    const mode = process.argv[2] || "";
    if (mode === 'recent-apps') sendCustomMenu(buildRecentApps());
    else if (mode === 'open-windows') sendCustomMenu(buildOpenWindows());
    else if (mode === 'clipboard') sendCustomMenu(buildClipboard());
    else if (mode === 'recent-files') sendCustomMenu(buildRecentFiles());
    else if (mode === 'color-picker') runColorPicker();
    else process.exit(1);
  '';

  defaultMenus = pkgs.writeText "kando-menus.json" (
    builtins.toJSON {
      version = pkgs.kando.version;
      menus = [
        {
          shortcut = "Control+Space";
          shortcutID = "kando-hub-v2";
          useFixedPosition = false;
          fixedMenuPosition = {
            x = 0.5;
            y = 0.5;
          };
          root = {
            type = "root";
            name = "Quick Hub";
            icon = "award_star";
            iconTheme = "material-symbols-rounded";
            activateWorkflow = {
              quickSelectKey = "Backspace";
              actions = [
                {
                  type = "close-menu";
                }
              ];
            };
            children = [
              (mkDynamicButton "Recent Apps" "history" "R" "recent-apps")
              (mkDynamicButton "Open Windows" "select_window" "O" "open-windows")
              (mkDynamicButton "Clipboard" "assignment" "C" "clipboard")
              (mkDynamicButton "Recent Files" "folder_open" "F" "recent-files")
              (mkSubmenu "Tools" "handyman" "T" [
                (mkHotkeyButton "Screenshot" "screenshot_monitor" "P" "Print")
                (mkCmdButton "Color Picker" "colorize" "K" "kando-dynamic-menu color-picker")
                (mkHotkeyButton "Dropdown Terminal" "dock_to_bottom" "D" "F12")
                (mkCmdButton "Terminal" "terminal" "T"
                  "sh -c 'command -v kgx >/dev/null && exec kgx || exec konsole'"
                )
                (mkCmdButton "Browser" "globe" "B" "zen-beta")
                (mkCmdButton "Files" "folder_shared" "F" "xdg-open ~")
                (mkCmdButton "Settings" "settings" "S"
                  "sh -c 'command -v gnome-control-center >/dev/null && exec gnome-control-center || exec systemsettings'"
                )
                {
                  type = "button";
                  name = "Kando Settings";
                  icon = "tune";
                  iconTheme = "material-symbols-rounded";
                  selectWorkflow = {
                    quickSelectKey = "E";
                    actions = [
                      {
                        type = "close-menu";
                      }
                      {
                        type = "open-settings";
                      }
                    ];
                  };
                }
              ])
              (mkSubmenu "Windows" "web_asset" "W" [
                (mkHotkeyButton "Toggle Maximize" "open_in_full" "F" "AltLeft+F10")
                (mkHotkeyButton "Cycle Width" "aspect_ratio" "W" "MetaLeft+KeyR")
                (mkHotkeyButton "Center Window" "center_focus_strong" "C" "MetaLeft+KeyC")
                (mkHotkeyButton "Float / Unfloat" "layers" "S" "MetaLeft+Space")
                (mkHotkeyButton "Next Workspace" "arrow_downward" "N" "ControlLeft+AltLeft+ArrowDown")
                (mkHotkeyButton "Previous Workspace" "arrow_upward" "P" "ControlLeft+AltLeft+ArrowUp")
                (mkHotkeyButton "Close Window" "cancel_presentation" "X" "AltLeft+F4")
              ])
              (mkSubmenu "Media" "play_circle" "M" [
                (mkCmdButton "Play / Pause" "play_pause" "P" "playerctl play-pause")
                (mkCmdButton "Next Track" "skip_next" "N" "playerctl next")
                (mkCmdButton "Previous Track" "skip_previous" "R" "playerctl previous")
                (mkCmdButton "Volume Up" "volume_up" "U" "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+")
                (mkCmdButton "Volume Down" "volume_down" "D" "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
                (mkCmdButton "Mute" "music_off" "M" "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
              ])
              (mkSubmenu "System" "power_settings_new" "S" [
                (mkCmdButton "Lock Screen" "lock" "L" "loginctl lock-session")
                (mkCmdButton "Suspend" "bedtime" "Z" "systemctl suspend")
                (mkCmdButton "Night Light" "nightlight" "N"
                  "sh -c 'cur=$(gsettings get org.gnome.settings-daemon.plugins.color night-light-enabled); if [ \"$cur\" = \"true\" ]; then gsettings set org.gnome.settings-daemon.plugins.color night-light-enabled false; else gsettings set org.gnome.settings-daemon.plugins.color night-light-enabled true; fi'"
                )
                (mkCmdButton "Do Not Disturb" "notifications_off" "B"
                  "sh -c 'cur=$(gsettings get org.gnome.desktop.notifications show-banners); if [ \"$cur\" = \"true\" ]; then gsettings set org.gnome.desktop.notifications show-banners false; else gsettings set org.gnome.desktop.notifications show-banners true; fi'"
                )
              ])
            ];
          };
        }
      ];
      collections = [
        {
          name = "Favorites";
          icon = "favorite";
          iconTheme = "material-symbols-rounded";
          tags = [ "favs" ];
        }
      ];
    }
  );
in
{
  home.packages = [
    pkgs.kando
    kandoDynamicMenu
  ];

  xdg.dataFile = {
    "applications/kando.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Kando
      NoDisplay=true
    '';

    "applications/menu.kando.Kando.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Kando
      Comment=The Cross-Platform Pie Menu
      Exec=${pkgs.kando}/bin/kando %U
      Icon=kando
      Terminal=false
      Categories=Utility;
      MimeType=x-scheme-handler/kando;
      StartupWMClass=menu.kando.Kando
    '';
  };

  xdg.configFile = {
    "autostart/kando.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Kando
      Comment=The Cross-Platform Pie Menu
      Exec=${pkgs.kando}/bin/kando
      Icon=kando
      Terminal=false
      Categories=Utility;
      StartupWMClass=menu.kando.Kando
      X-GNOME-Autostart-enabled=true
    '';

    "kando/menu-themes/ubuntu-yaru/theme.json".text = builtins.toJSON {
      name = "Ubuntu Yaru";
      author = "Local";
      license = "CC0-1.0";
      themeVersion = "1.0";
      engineVersion = 1;
      maxMenuRadius = 165;
      centerTextWrapWidth = 96;
      drawChildrenBelow = true;
      drawSelectionWedges = true;
      colors = {
        surface-color = "rgba(44, 44, 44, 0.94)";
        center-color = "rgba(32, 32, 32, 0.96)";
        accent-color = "#e95420";
        accent-glow-color = "rgba(233, 84, 32, 0.42)";
        text-color = "#f7f7f7";
        border-color = "rgba(255, 255, 255, 0.13)";
        wedge-highlight-color = "rgba(233, 84, 32, 0.16)";
        wedge-color = "rgba(22, 22, 22, 0.22)";
      };
      layers = [
        {
          class = "arrow-layer";
          content = "none";
        }
        {
          class = "icon-layer";
          content = "icon";
        }
        {
          class = "quick-key";
          content = "quick-select-key";
        }
      ];
    };

    "kando/menu-themes/ubuntu-yaru/theme.css".text = ''
      .menu-node {
        --child-distance: 108px;
        --grandchild-distance: 26px;

        --center-size: 104px;
        --child-size: 56px;
        --grandchild-size: 14px;
        --connector-width: 6px;

        --menu-transition: all 180ms cubic-bezier(0.22, 1, 0.36, 1);
        --opacity-transition: opacity 150ms cubic-bezier(0.22, 1, 0.36, 1);

        transition: var(--menu-transition);

        /* Positioning ------------------------------------------------------------------ */

        &.child {
          transform: translate(
            calc(max(var(--child-distance), 10px * var(--sibling-count)) * var(--dir-x)),
            calc(max(var(--child-distance), 10px * var(--sibling-count)) * var(--dir-y))
          );
        }

        &.grandchild {
          transform: translate(
            calc(var(--grandchild-distance) * var(--dir-x)),
            calc(var(--grandchild-distance) * var(--dir-y))
          );
        }

        /* Theme Layers ----------------------------------------------------------------- */

        .icon-container {
          opacity: 0;
          color: var(--text-color);
          transition: var(--opacity-transition), transform 180ms cubic-bezier(0.22, 1, 0.36, 1);
          margin: 16%;
          width: 68% !important;
          height: 68% !important;

          & img {
            width: 100%;
            height: 100%;
            object-fit: contain;
            display: block;
          }
        }

        .icon-layer {
          position: absolute;
          border-radius: 50%;
          border: 1px solid var(--border-color);
          box-shadow:
            0 8px 24px rgba(0, 0, 0, 0.45),
            0 2px 6px rgba(0, 0, 0, 0.25),
            inset 0 1px 0 rgba(255, 255, 255, 0.08);
          backdrop-filter: blur(16px);
          transition: var(--menu-transition);
          z-index: 1;
        }

        .arrow-layer {
          position: absolute;
          opacity: 0;
          pointer-events: none;
          transition: var(--menu-transition);
          z-index: 2;
        }

        /* Active center hub ------------------------------------------------------------ */

        &.active > .icon-layer {
          top: calc(-1 * var(--center-size) / 2);
          left: calc(-1 * var(--center-size) / 2);
          width: var(--center-size);
          height: var(--center-size);
          background-color: var(--center-color);
        }

        &.active > .arrow-layer {
          width: 0;
          height: 0;
          border-left: 7px solid transparent;
          border-right: 7px solid transparent;
          border-bottom: 9px solid var(--accent-color);
          left: -7px;
          top: -4px;
          transform: scale(0.85) rotate(var(--pointer-angle))
            translateY(calc(-0.5 * var(--center-size) - 6px));
          filter: drop-shadow(0 0 6px var(--accent-glow-color));
        }

        &.active:has(> .hovered) > .icon-layer {
          border-color: rgba(233, 84, 32, 0.45);

          & > .icon-container {
            opacity: 0;
          }
        }

        &.active:has(.hovered) > .arrow-layer {
          opacity: 1;
          transform: rotate(var(--hovered-child-angle))
            translateY(calc(-0.5 * var(--center-size) - 6px));
        }

        &.active:has(.clicked) > .arrow-layer {
          transform: rotate(var(--pointer-angle))
            translateY(calc(-0.5 * var(--center-size) - 6px));
        }

        &.active.hovered > .icon-layer {
          border-color: var(--accent-color);
          box-shadow:
            0 8px 24px rgba(0, 0, 0, 0.45),
            0 0 18px var(--accent-glow-color),
            inset 0 1px 0 rgba(255, 255, 255, 0.12);
        }

        /* Parent and child nodes ------------------------------------------------------- */

        &.parent > .icon-layer,
        &.child > .icon-layer {
          top: calc(-1 * var(--child-size) / 2);
          left: calc(-1 * var(--child-size) / 2);
          width: var(--child-size);
          height: var(--child-size);
          background-color: var(--surface-color);
        }

        &.parent > .icon-layer > .icon-container,
        &.child > .icon-layer > .icon-container,
        &.active > .icon-layer > .icon-container {
          opacity: 1;
        }

        &.parent.hovered > .icon-layer,
        &.child.hovered > .icon-layer {
          transform: scale(1.14);
          background-color: var(--accent-color);
          border-color: rgba(255, 255, 255, 0.24);
          box-shadow:
            0 6px 20px var(--accent-glow-color),
            0 2px 8px rgba(0, 0, 0, 0.35),
            inset 0 1px 0 rgba(255, 255, 255, 0.24);

          & > .icon-container {
            color: #ffffff;
          }
        }

        &.parent.hovered.clicked > .icon-layer,
        &.child.hovered.clicked > .icon-layer,
        &.active.hovered.clicked > .icon-layer {
          transform: scale(0.94);
        }

        /* Grandchild nodes ------------------------------------------------------------- */

        &.grandchild > .icon-layer {
          top: calc(-1 * var(--grandchild-size) / 2);
          left: calc(-1 * var(--grandchild-size) / 2);
          width: var(--grandchild-size);
          height: var(--grandchild-size);
          background-color: var(--surface-color);
          opacity: 0.7;
          backdrop-filter: none;
        }

        &.dragged {
          transition: none;
        }

        /* Connectors ------------------------------------------------------------------- */

        .connector {
          transition: var(--menu-transition);
          height: var(--connector-width);
          top: calc(-1 * var(--connector-width) / 2);
          border-radius: calc(var(--connector-width) / 2);
          background-color: var(--border-color);
        }

        &:has(.dragged) > .connector {
          transition: none;
        }

        &.hovered > .connector,
        &.active > .connector {
          background-color: var(--accent-color);
          box-shadow: 0 0 10px var(--accent-glow-color);
        }

        /* Quick Keys ------------------------------------------------------------------- */

        .quick-key {
          position: absolute;
          top: calc(-1 * var(--dir-y, 0) * 28px);
          left: calc(-1 * var(--dir-x, 0) * 28px);
          transform: translate(-50%, -50%);
          width: 20px;
          height: 20px;
          box-sizing: border-box;
          border-radius: 50%;
          border: 1px solid var(--border-color);
          background-color: var(--center-color);
          box-shadow: 0 2px 6px rgba(0, 0, 0, 0.45);
          color: var(--text-color);
          font-family: 'Ubuntu Sans', system-ui, sans-serif;
          font-size: 11px;
          font-weight: 700;
          line-height: 18px;
          text-align: center;
          text-transform: uppercase;
          white-space: nowrap;
          opacity: 0;
          z-index: 3;
          pointer-events: none;
          transition: var(--opacity-transition), var(--menu-transition);
        }

        &.child:not(.dragged) > .quick-key {
          opacity: 1;
        }

        &.child.hovered > .quick-key {
          background-color: var(--accent-color);
          border-color: rgba(255, 255, 255, 0.28);
          color: #ffffff;
        }
      }

      /* Center Text -------------------------------------------------------------------- */

      .center-text {
        color: var(--text-color);
        font-family: 'Ubuntu Sans', system-ui, sans-serif;
        font-size: 14px;
        font-weight: 500;
        line-height: 20px;
        transition: var(--opacity-transition);
      }

      /* Selection Wedges --------------------------------------------------------------- */

      .selection-wedges {
        mask: radial-gradient(
          circle at var(--center-x) var(--center-y),
          black 96px,
          transparent 220px
        );
        background: var(--wedge-color);

        &.hovered {
          --width: calc(var(--end-angle) - var(--start-angle));
          background: conic-gradient(
            from calc(var(--start-angle)) at var(--center-x) var(--center-y),
            var(--wedge-highlight-color) var(--width),
            var(--wedge-color) var(--width)
          );
        }
      }
    '';
  };

  home.activation.seedKandoConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    configFile="$HOME/.config/kando/config.json"
    if [ ! -f "$configFile" ]; then
      run mkdir -p "$(dirname "$configFile")"
      run cp ${defaultConfig} "$configFile"
      run chmod 644 "$configFile"
    fi

    menusFile="$HOME/.config/kando/menus.json"
    if [ ! -f "$menusFile" ] || grep -qE '"x-terminal-emulator"|"shortcutID":[[:space:]]*"main-menu"' "$menusFile"; then
      run mkdir -p "$(dirname "$menusFile")"
      run cp ${defaultMenus} "$menusFile"
      run chmod 644 "$menusFile"
    fi
  '';
}
