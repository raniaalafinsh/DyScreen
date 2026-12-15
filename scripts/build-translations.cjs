// Builds the JSON catalog used by React and Flutter from readable translation rows.
const fs = require('node:fs');
const catalog = {};
for (const row of fs.readFileSync('shared/translations.tsv','utf8').replace(/^\uFEFF/,'').split(/\r?\n/)) {
 if (!row.trim()) continue;
 const parts=row.split('|'); if(parts.length!==3) throw new Error('Invalid translation row: '+row);
 const [en,he,ar]=parts; if(catalog[en]) throw new Error('Duplicate text: '+en);
 catalog[en]={he,ar};
}
fs.writeFileSync('shared/translations.json',JSON.stringify(catalog,null,2)+'\n');
console.log('Built '+Object.keys(catalog).length+' shared translations.');
