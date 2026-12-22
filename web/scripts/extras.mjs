import {copyFileSync} from "node:fs";
for(const name of ["pdf","pdf.worker"])copyFileSync("node_modules/pdfjs-dist/build/"+name+".min.mjs","build/"+name+".js");
copyFileSync("node_modules/pdfjs-dist/LICENSE","build/pdf-license.txt");
