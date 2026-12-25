const { app, BrowserWindow, shell, Menu } = require("electron");
const http = require("http");
const fs = require("fs");
const path = require("path");

// Fixed localhost port so Clerk auth, IndexedDB & localStorage persist across restarts.
const PREFERRED_PORT = 41731;
let localServer = null;
let mainWindow = null;

function resolveIndexHtmlPath() {
  const localWww = path.join(__dirname, "www", "index.html");
  if (fs.existsSync(localWww)) return localWww;
  return path.join(__dirname, "..", "www", "index.html");
}

function startStaticServer() {
  const indexPath = resolveIndexHtmlPath();
  return new Promise((resolve, reject) => {
    const server = http.createServer((req, res) => {
      fs.readFile(indexPath, (err, data) => {
        if (err) {
          res.writeHead(500, { "Content-Type": "text/plain; charset=utf-8" });
          res.end("Could not load Spendfit app.");
          return;
        }
        res.writeHead(200, {
          "Content-Type": "text/html; charset=utf-8",
          "Cache-Control": "no-store"
        });
        res.end(data);
      });
    });

    server.on("error", (err) => {
      if (err && err.code === "EADDRINUSE") {
        server.listen(0, "127.0.0.1", () => resolve(server));
      } else {
        reject(err);
      }
    });

    server.listen(PREFERRED_PORT, "127.0.0.1", () => resolve(server));
  });
}

function createWindow(port) {
  Menu.setApplicationMenu(null);
  const appOrigin = `http://127.0.0.1:${port}`;

  mainWindow = new BrowserWindow({
    width: 1024,
    height: 760,
    minWidth: 420,
    minHeight: 620,
    title: "Spendfit",
    backgroundColor: "#F3F6FB",
    autoHideMenuBar: true,
    webPreferences: {
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: true
    }
  });

  mainWindow.webContents.setWindowOpenHandler(({ url }) => {
    if (url && /^https?:\/\//i.test(url) && !url.startsWith(appOrigin)) {
      shell.openExternal(url);
      return { action: "deny" };
    }
    return { action: "allow" };
  });

  mainWindow.loadURL(appOrigin);

  mainWindow.on("closed", () => {
    mainWindow = null;
  });
}

const gotLock = app.requestSingleInstanceLock();
if (!gotLock) {
  app.quit();
} else {
  app.on("second-instance", () => {
    if (mainWindow) {
      if (mainWindow.isMinimized()) mainWindow.restore();
      mainWindow.focus();
    }
  });

  app.whenReady().then(async () => {
    localServer = await startStaticServer();
    const address = localServer.address();
    createWindow(address.port);

    app.on("activate", () => {
      if (BrowserWindow.getAllWindows().length === 0 && localServer) {
        createWindow(localServer.address().port);
      }
    });
  });

  app.on("window-all-closed", () => {
    if (localServer) {
      localServer.close();
      localServer = null;
    }
    if (process.platform !== "darwin") {
      app.quit();
    }
  });
}
