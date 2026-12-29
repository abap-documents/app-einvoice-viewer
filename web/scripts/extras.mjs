import {copyFileSync,readFileSync,writeFileSync} from "node:fs";
for(const name of ["pdf","pdf.worker"])copyFileSync("node_modules/pdfjs-dist/build/"+name+".min.mjs","build/"+name+".js");
copyFileSync("node_modules/pdfjs-dist/LICENSE","build/pdf-license.txt");
const page=readFileSync("build/index.html","utf8"),limited=page.replace("<script",()=>'<script src="limit.js"></script><script');
if(limited===page)throw Error("No script in index.html");
writeFileSync("build/index.html",limited);
