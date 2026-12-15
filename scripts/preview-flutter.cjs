// Serves the styled Flutter browser preview and proxies image analysis to Django.
const http=require('node:http'),fs=require('node:fs'),path=require('node:path');
const serveVideo=require('./serve-video.cjs');
const root=path.resolve(__dirname,'../build/flutter-styled');
const mime={'.html':'text/html; charset=utf-8','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.png':'image/png','.jpg':'image/jpeg','.svg':'image/svg+xml','.woff2':'font/woff2'};
http.createServer((req,res)=>{
 const url=new URL(req.url,'http://localhost');
 if(url.pathname==='/api/analyze/'){
  const upstream=http.request({hostname:'127.0.0.1',port:8000,path:'/api/analyze/',method:req.method,headers:{...req.headers,host:'127.0.0.1:8000',origin:'http://localhost'}},r=>{res.writeHead(r.statusCode,r.headers);r.pipe(res);});
  upstream.setTimeout(125000,()=>upstream.destroy());upstream.on('error',()=>{if(res.headersSent){res.destroy();return;}res.writeHead(502,{'Content-Type':'application/json'});res.end(JSON.stringify({error:'backend_unavailable'}));});req.pipe(upstream);return;
 }
 try {
  const file = path.resolve(root, '.' + decodeURIComponent(
   url.pathname === '/' ? '/index.html' : url.pathname,
  ));
  if (!file.startsWith(root + path.sep) || !['GET', 'HEAD'].includes(req.method)) {
   res.writeHead(404).end();
   return;
  }
  const isVideo = path.extname(file) === '.mp4';
  // Flutter can write the asset name with its URL escapes intact.
  const assetFile = isVideo && !fs.existsSync(file)
   ? path.join(path.dirname(file), encodeURIComponent(path.basename(file)))
   : file;
  const info = fs.statSync(assetFile);
  if (!info.isFile()) {
   res.writeHead(404).end();
   return;
  }
  if (isVideo) {
   serveVideo(req, res, assetFile, info.size);
   return;
  }
  res.writeHead(200, {
   'Content-Type': mime[path.extname(file)] || 'application/octet-stream',
   'Cache-Control': 'no-store',
  });
  if (req.method === 'HEAD') res.end();
  else fs.createReadStream(file).on('error', () => res.destroy()).pipe(res);
 } catch {
  res.writeHead(404).end();
 }
}).listen(9203,'127.0.0.1',()=>console.log('Styled Flutter preview: http://127.0.0.1:9203/'));
