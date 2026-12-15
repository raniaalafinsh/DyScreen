import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { readFile } from "node:fs/promises";
import net from "node:net";
import { test } from "node:test";
import { fileURLToPath } from "node:url";

const origin = process.env.DYSCREEN_TEST_URL || "http://127.0.0.1:9300";
const fixture = process.env.DYSCREEN_TEST_IMAGE;

function upload(language, bytes, filename = "sample.png") {
  const body = new FormData();
  body.set("language", language);
  body.set("photo", new Blob([bytes], { type: "image/png" }), filename);
  return fetch(origin + "/api/analyze/", { method: "POST", body, signal: AbortSignal.timeout(120000) });
}

test("built React site and proxied Django health endpoint respond", async () => {
  const home = await fetch(origin);
  assert.equal(home.status, 200);
  assert.match(await home.text(), /DyScreen.*Handwriting Research/);
  for (const asset of ["/app.js", "/app.css"]) {
    const response = await fetch(origin + asset);
    assert.equal(response.status, 200);
    assert.ok((await response.arrayBuffer()).byteLength > 0);
  }
  const health = await fetch(origin + "/api/health/");
  assert.equal(health.status, 200);
  assert.equal((await health.json()).status, "ok");
});

test("Hebrew upload reaches the real model and returns the results contract", async () => {
  assert.ok(fixture, "Set DYSCREEN_TEST_IMAGE to the generated synthetic PNG.");
  const response = await upload("he", await readFile(fixture));
  assert.equal(response.status, 200);
  assert.equal(response.headers.get("cache-control"), "no-store");
  const data = await response.json();
  assert.ok(Number.isFinite(data.model_score) && data.model_score >= 0 && data.model_score <= 1);
  assert.ok(Math.abs(data.classification_cutoff - 0.6621028780937195) < 1e-12);
  assert.deepEqual(Object.keys(data.metrics).sort(), [
    "above_baseline", "below_baseline", "large_gaps", "lines", "word_gaps", "words",
  ]);
  for (const key of ["annotated_image", "heatmap_image"]) {
    assert.equal(Buffer.from(data[key], "base64").subarray(0, 8).toString("hex"), "89504e470d0a1a0a");
  }
});

test("the proxy preserves corrupt-image and unsupported-language errors", async () => {
  const invalid = await upload("he", "broken image");
  assert.equal(invalid.status, 400);
  assert.deepEqual(await invalid.json(), { error: "invalid_photo" });
  const arabic = await upload("ar", "unused");
  assert.equal(arabic.status, 422);
  assert.deepEqual(await arabic.json(), { error: "arabic_model_not_available" });
});

test("a disconnected backend produces a recoverable JSON 502", async (t) => {
  // Reserve a dynamic port, then close it so the test points to no listener.
  const reservation = net.createServer();
  await new Promise((resolve, reject) => {
    reservation.once("error", reject);
    reservation.listen(0, "127.0.0.1", resolve);
  });
  const apiPort = reservation.address().port;
  await new Promise((resolve) => reservation.close(resolve));
  const child = spawn(process.execPath, [
    "--preserve-symlinks", "--preserve-symlinks-main",
    fileURLToPath(new URL("../react-web/server.mjs", import.meta.url)),
  ], {
    env: { ...process.env, PORT: "0", DYSCREEN_HOST: "127.0.0.1", DYSCREEN_API_PORT: String(apiPort) },
    stdio: ["ignore", "pipe", "pipe"],
  });
  t.after(() => child.kill());
  const url = await new Promise((resolve, reject) => {
    let output = "";
    let stderr = "";
    const timer = setTimeout(() => reject(new Error("React proxy did not start")), 10000);
    child.once("error", (error) => { clearTimeout(timer); reject(error); });
    child.once("exit", (code) => { clearTimeout(timer); reject(new Error("Proxy exit " + code + " " + stderr)); });
    child.stderr.on("data", (chunk) => { stderr += chunk; });
    child.stdout.on("data", (chunk) => {
      output += chunk;
      const match = output.match(/http:\/\/127\.0\.0\.1:(\d+)/);
      if (match) { clearTimeout(timer); resolve(match[0]); }
    });
  });
  const response = await fetch(url + "/api/health/");
  assert.equal(response.status, 502);
  assert.equal((await response.json()).error, "backend_unavailable");
});
