// Builds the React interface and copies its HTML into dist for the web server.
import { build } from "esbuild";
import { mkdir, copyFile, cp, readFile } from "node:fs/promises";

await mkdir("dist", { recursive: true });
await build({
  entryPoints: ["src/main.jsx"],
  bundle: true,
  preserveSymlinks: true,
  tsconfigRaw: {},
  minify: true,
  outfile: "dist/app.js",
  jsx: "automatic",
  target: ["safari15", "chrome100"],
  define: { "process.env.NODE_ENV": '"production"' },
});
await copyFile("index.html", "dist/index.html");
await cp("public", "dist", { recursive: true, filter: async (source, destination) => {
  if (!source.endsWith('.mp4')) return true;
  try { return !(await readFile(source)).equals(await readFile(destination)); }
  catch { return true; }
} });
console.log("Built DyScreen React.");
