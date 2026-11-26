// 零依赖静态文件服务器，支持 --port / --host 参数转发
// 用法: node serve.mjs --port 7100 --host 127.0.0.1
import http from "node:http";
import { readFile } from "node:fs/promises";
import { extname, join, normalize } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = fileURLToPath(new URL(".", import.meta.url));
const args = process.argv.slice(2);
function argOf(name, fallback) {
  const i = args.indexOf(`--${name}`);
  return i !== -1 && args[i + 1] ? args[i + 1] : fallback;
}
const PORT = Number(process.env.PORT || argOf("port", 7100));
const HOST = process.env.HOST || argOf("host", "127.0.0.1");
// 可选访问口令：设置 AWBM_TOKEN 后，首次访问需带 ?token=XXX，校验通过种 cookie 后续免带
const TOKEN = process.env.AWBM_TOKEN || "";

const MIME = {
  ".html": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".mjs": "text/javascript; charset=utf-8",
  ".json": "application/json",
  ".png": "image/png",
  ".jpg": "image/jpeg",
  ".svg": "image/svg+xml",
  ".ico": "image/x-icon",
  ".yaml": "text/yaml; charset=utf-8",
  ".md": "text/markdown; charset=utf-8",
};

http
  .createServer(async (req, res) => {
    try {
      const url = new URL(req.url, "http://x");
      // ---- 访问口令校验 ----
      if (TOKEN) {
        const cookieOk = (req.headers.cookie || "").includes(`awbm_auth=${TOKEN}`);
        const queryOk = url.searchParams.get("token") === TOKEN;
        if (queryOk && !cookieOk) {
          url.searchParams.delete("token");
          res.writeHead(302, {
            Location: url.pathname + (url.search || ""),
            "Set-Cookie": `awbm_auth=${TOKEN}; Path=/; HttpOnly; SameSite=Lax; Max-Age=604800`,
          });
          return res.end();
        }
        if (!cookieOk && !queryOk) {
          res.writeHead(401, { "Content-Type": "text/html; charset=utf-8" });
          return res.end("<h1>401</h1><p>需要访问口令（链接中带 ?token=...）</p>");
        }
      }
      let path = decodeURIComponent(url.pathname);
      if (path.endsWith("/")) path += "index.html";
      const file = normalize(join(ROOT, path));
      if (!file.startsWith(ROOT)) throw new Error("forbidden");
      const data = await readFile(file);
      res.writeHead(200, { "Content-Type": MIME[extname(file)] || "application/octet-stream" });
      res.end(data);
    } catch {
      res.writeHead(404, { "Content-Type": "text/plain; charset=utf-8" });
      res.end("404 Not Found");
    }
  })
  .listen(PORT, HOST, () => console.log(`Anchor WBM docs → http://${HOST}:${PORT}/`));
