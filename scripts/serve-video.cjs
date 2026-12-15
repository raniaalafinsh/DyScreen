const { createReadStream } = require("node:fs");

module.exports = function serveVideo(request, response, file, size) {
  const headers = {
    "Content-Type": "video/mp4",
    "Accept-Ranges": "bytes",
    "Content-Length": size,
  };
  let streamOptions;
  if (request.method === "GET" && request.headers.range) {
    const range = /^bytes=(\d*)-(\d*)$/.exec(request.headers.range);
    if (range) {
      const [, first, last] = range;
      const start = first ? Number(first) : Math.max(0, size - Number(last));
      const end = first && last ? Math.min(Number(last), size - 1) : size - 1;
      if (start > end) {
        response.writeHead(416, { "Content-Range": "bytes */" + size }).end();
        return;
      }
      headers["Content-Range"] = "bytes " + start + "-" + end + "/" + size;
      headers["Content-Length"] = end - start + 1;
      streamOptions = { start, end };
    }
  }
  response.writeHead(streamOptions ? 206 : 200, headers);
  if (request.method === "HEAD") {
    response.end();
    return;
  }
  createReadStream(file, streamOptions)
    .on("error", () => response.destroy())
    .pipe(response);
};
