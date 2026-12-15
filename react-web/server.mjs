// Serves the built React website and forwards analysis requests to Django.
import http from "node:http";
import { createReadStream } from "node:fs";
import { stat } from "node:fs/promises";
import serveVideo from "../scripts/serve-video.cjs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("./dist/", import.meta.url));
const host = process.env.DYSCREEN_HOST || "127.0.0.1";
const port = Number(process.env.PORT || 9300);
const apiPort = Number(process.env.DYSCREEN_API_PORT || 8000);
const mime = {
  ".png": "image/png",
  ".svg": "image/svg+xml",
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript",
  ".css": "text/css",
};

http
  .createServer(async (request, response) => {
    const url = new URL(request.url, "http://localhost");
    if (["/api/analyze/", "/api/health/"].includes(url.pathname)) {
      const upstream = http.request(
        {
          hostname: "127.0.0.1",
          port: apiPort,
          path: url.pathname,
          method: request.method,
          headers: {
            ...request.headers,
            host: "127.0.0.1:" + apiPort,
            origin: "http://localhost",
          },
        },
        (result) => {
          response.writeHead(result.statusCode, result.headers);
          result.pipe(response);
        },
      );
      upstream.setTimeout(125000, () => upstream.destroy());
      upstream.on("error", () => {
        if (response.headersSent) {
          response.destroy();
          return;
        }
        response.writeHead(502, { "Content-Type": "application/json" });
        response.end(
          JSON.stringify({
            error: "backend_unavailable",
            message:
              "Start Django with scripts/run-backend.ps1, then try again.",
          }),
        );
      });
      request.on("aborted", () => upstream.destroy());
      request.pipe(upstream);
      return;
    }
    try {
      const file = path.resolve(
        root,
        "." +
          decodeURIComponent(
            url.pathname === "/" ? "/index.html" : url.pathname,
          ),
      );
      if (
        !file.startsWith(root.endsWith(path.sep) ? root : root + path.sep) ||
        !["GET", "HEAD"].includes(request.method)
      ) {
        response.writeHead(404).end();
        return;
      }
      const info = await stat(file);
      if (!info.isFile()) {
        response.writeHead(404).end();
        return;
      }
      if (path.extname(file) === ".mp4") {
        serveVideo(request, response, file, info.size);
        return;
      }
      response.writeHead(200, {
        "Content-Type": mime[path.extname(file)] || "application/octet-stream",
        "Cache-Control": "no-store",
      });
      if (request.method === "HEAD") response.end();
      else
        createReadStream(file)
          .on("error", () => response.destroy())
          .pipe(response);
    } catch {
      response.writeHead(404).end();
    }
  })
  .on("error", (error) => {
    console.error(
      error.code === "EADDRINUSE"
        ? "Port " +
            port +
            " is already in use. Close the previous React server and retry."
        : "Could not start DyScreen: " + error.message,
    );
    process.exitCode = 1;
  })
  .listen(port, host, function () {
    console.log("DyScreen React listening on http://" + host + ":" + this.address().port);
  }
  );
