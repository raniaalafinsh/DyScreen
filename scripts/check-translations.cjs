// Checks catalog integrity so both interfaces receive complete, valid translations.
const fs=require('node:fs');
const catalog=JSON.parse(fs.readFileSync('shared/translations.json','utf8'));
const rows=fs.readFileSync('shared/translations.tsv','utf8').replace(/^\uFEFF/,'').trim().split(/\r?\n/);
for(const row of rows){const [en,he,ar]=row.split('|');if(catalog[en]?.he!==he||catalog[en]?.ar!==ar)throw Error('Regenerate translations.json: '+en);}
for(const [key,entry] of Object.entries(catalog)){
 if(!entry.he?.trim()||!entry.ar?.trim())throw Error('Incomplete translation: '+key);
 if(/[�]/.test(key+entry.he+entry.ar))throw Error('Broken encoding: '+key);
}
for(const required of ['Home','About us','Need a handwriting sample?','Model score','New analysis','Interface language'])if(!catalog[required])throw Error('Missing required text: '+required);
console.log('Translation catalog checked: '+Object.keys(catalog).length+' entries in Hebrew and Arabic.');
