// Serves a built web app folder (default build/web) on a port (default 8080), with the
// WebAssembly content type that streaming compilation needs.
import http from "node:http";
import fs from "node:fs";
import path from "node:path";

const root = path.resolve(process.argv[2] || "build/web");
const port = Number(process.argv[3] || 8080);
const types = { ".html": "text/html", ".js": "text/javascript", ".css": "text/css", ".json": "application/json", ".wasm": "application/wasm", ".png": "image/png" };

http.createServer((request, response) => {
  let file = decodeURIComponent(request.url.split("?")[0]);
  if (file.endsWith("/")) file += "index.html";
  file = path.join(root, path.normalize(file));
  if (!file.startsWith(root)) { response.writeHead(403); response.end(); return; }
  fs.readFile(file, (error, data) => {
    if (error) { response.writeHead(404); response.end(); return; }
    response.writeHead(200, { "Content-Type": types[path.extname(file)] || "application/octet-stream", "Cache-Control": "no-store" });
    response.end(data);
  });
}).listen(port, () => console.log(`Dao Pack at http://localhost:${port}`));
