const el = id => document.getElementById(id);
function say(message) { el("status").textContent=message }
function download(name,data) {
 const a=document.createElement("a");
 a.download=name; a.href=URL.createObjectURL(new Blob([data]));
 a.click(); setTimeout(()=>URL.revokeObjectURL(a.href),10000);
}
let url,due,model;
el("pdf").onchange=async e=>{
 el("reference").value="";el("result").textContent="";const file=e.target.files[0];el("view").src="about:blank";el("printed").value="";compare();
 if(url)URL.revokeObjectURL(url);
 if(!file||file.type!=="application/pdf"||await file.slice(0,5).text()!=="%PDF-")return say("Choose a PDF.");
 url=URL.createObjectURL(file);el("view").src=url;
};
function cents(s){
 const m=/^(-?)(\d{1,15})(?:[.,](\d{1,2}))?$/.exec(s.trim());
 if(m)return BigInt(m[1]+m[2]+(m[3]||"").padEnd(2,"0"));
}
function compare(){
 const printed=cents(el("printed").value);
 if(printed==null||due==null){el("diff").textContent=" Enter a value with up to two decimals.";return}
 const delta=printed-due;
 el("diff").textContent=delta===0n?" Amounts match":" Printed minus XML in hundredths = "+delta;
}
el("printed").oninput=compare;
// the encoding an XML file names for itself, or the one its first bytes show
function decode(data){
 const [a,b]=data,head=new TextDecoder("latin1").decode(data.slice(0,200));
 const named=/^<\?xml[^>]*?encoding\s*=\s*["']([\w.:-]+)/.exec(head)?.[1]||"utf-8";
 const name=a===0xff&&b===0xfe||a===0x3c&&b===0?"utf-16le":a===0xfe&&b===0xff||a===0&&b===0x3c?"utf-16be":/^(utf-16|ucs-2)/i.test(named)?"utf-8":named;
 return new TextDecoder(name).decode(data);
}
el("xml").onchange=async e=>{
 model=null;el("result").textContent="";el("json").disabled=true;el("duplicate").textContent="";due=undefined;compare();el("source").value="";el("amount").textContent="No amount";
 const file=e.target.files[0];if(!file||file.size>10000000)return say("Choose XML under 10 MB.");
 let data;
 try{data=decode(new Uint8Array(await file.arrayBuffer()))}catch{return say("Unsupported encoding or unreadable file.")}
 if(/<!DOCTYPE/i.test(data))return say("Unsupported document type.");
 const doc=new DOMParser().parseFromString(data,"application/xml");
 const find=name=>Array.from(doc.getElementsByTagNameNS("*",name));
 const amounts=[...find("DuePayableAmount"),...find("PayableAmount")].filter(n=>["LegalMonetaryTotal","SpecifiedTradeSettlementHeaderMonetarySummation"].includes(n.parentNode.localName));
 if(find("parsererror").length||amounts.length!==1)return say("Expected one CII or UBL amount due.");
 const amount=amounts[0],value=amount.textContent.trim();
 due=cents(value);
 if(due==null)return say("Expected up to two decimals.");
 el("amount").textContent="XML · "+value+" "+(amount.getAttribute("currencyID")||find("InvoiceCurrencyCode")[0]?.textContent||"");
 const valueOf=(node,...names)=>names.map(n=>node?.getElementsByTagNameNS("*",n)[0]?.textContent.trim()).find(Boolean)||"";
 const invoice={
   id:valueOf(find("ExchangedDocument")[0]||doc.documentElement,"ID"),
   seller:valueOf(find("SellerTradeParty")[0]||find("AccountingSupplierParty")[0],"RegistrationName","Name"),
   currency:amount.getAttribute("currencyID")||valueOf(doc,"InvoiceCurrencyCode","DocumentCurrencyCode"),
   amountDue:value,
   lines:["InvoiceLine","CreditNoteLine","IncludedSupplyChainTradeLineItem"].flatMap(n=>find(n).map(line=>({
     id:valueOf(line,"LineID","ID"),name:valueOf(line,"Name"),quantity:valueOf(line,"InvoicedQuantity","CreditedQuantity","BilledQuantity"),
     net:valueOf(line,"LineExtensionAmount","LineTotalAmount")
   })))
 };
 model=invoice;
 if(invoice.id&&invoice.seller){
   const key=JSON.stringify([invoice.seller,invoice.id]);
   if(seen.has(key))el("duplicate").textContent="Possible duplicate — same supplier and invoice ID in this tab.";
   seen.add(key);
 }
 el("json").disabled=false;el("json").onclick=()=>download("invoice.json",JSON.stringify(invoice,null,2));
 el("source").value=data;say("");compare();
};
const seen=new Set();
// PDF.js keeps a failed load of its worker for good: it starts only when the file is there.
const worker=new URL("./pdf.worker.js",location.href).href;
let reader;
const loadReader=async()=>{
 if(!(await fetch(worker)).ok)throw Error();
 const pdf=await import("./pdf.js");
 pdf.GlobalWorkerOptions.workerSrc=worker;
 return pdf;
};
el("read").onclick=async()=>{
 const file=el("pdf").files[0];
 let task;
 try{
  el("printed").value="";compare();
  if(!file||file.size>10000000)throw Error();
  const pdf=reader||=await loadReader().catch(()=>null);
  if(!pdf)return say("The PDF reader could not be loaded. Check the connection and try again.");
  task=pdf.getDocument({data:new Uint8Array(await file.arrayBuffer()),isEvalSupported:false});
  task.onPassword=()=>task.destroy();
  const doc=await task.promise;
  if(doc.numPages>30)throw Error();
  const values=[],rows=[];
  for(let i=1;i<=doc.numPages;i++){
   const content=await (await doc.getPage(i)).getTextContent();
   const raw=content.items.map(x=>x.str+(x.hasEOL?"\n":" ")).join("");
   rows.push(...parseLines(raw));
   const text=content.items.map(x=>x.str).join(" ");
   for(const match of text.matchAll(/\bamount due\s*[:=]?\s*(?:EUR|€)?\s*(-?(?:\d{1,3}(?:[.,]\d{3})+|\d+)[.,]\d{2})(?!\d)/gi)){
    const v=match[1];
    values.push(v.slice(0,-3).replace(/[.,]/g,"")+"."+v.slice(-2));
   }
  }
  if(rows.length&&file===el("pdf").files[0])el("reference").value=rows.join("\n");
  if(values.length!==1||file!==el("pdf").files[0])throw Error();
  el("printed").value=values[0];compare();say("Check amount and currency against the original PDF.");
 }catch{say("No unique amount found. Use manual entry (10 MB, 30 pages, unencrypted PDF with text).")}
 finally{await task?.destroy()}
};
function parseLines(raw){
 return raw.split(/\r?\n/).flatMap(line=>{
  const hit=/^\s*([\w.-]+)\s+.+?\s+x\s+([\d.,]+)\s+(-?\d+[.,]\d{2})\s+[A-Z]{3}\s*$/.exec(line);
  return hit?[hit.slice(1).join(";")]:[];
 });
}
el("reference").oninput=()=>el("result").textContent="";
el("linecheck").onclick=()=>{
 const out=el("result");
 if(!model||!model.lines.length||!el("reference").value.trim()||el("reference").value.length>100000){
   out.textContent="Load XML and reference lines.";return;
 }
 const problems=[],indexed=new Map(),seen=new Set();
 const quantity=raw=>{
   const s=raw.trim().replace(",",".");
   return /^-?\d+(?:\.\d+)?$/.test(s)?s.replace(/(\.\d*?)0+$/,"$1").replace(/\.$/,"").replace(/^0+(?=\d)/,""):null;
 };
 for(const row of model.lines){
   if(!row.id||indexed.has(row.id))problems.push("Missing or repeated XML ID "+row.id);
   indexed.set(row.id,row);
 }
 for(const line of el("reference").value.trim().split(/\r?\n/)){
   const parts=line.split(";").map(v=>v.trim()),[id,q,value]=parts;
   if(parts.length!==3||!id||seen.has(id)||quantity(q)==null||cents(value)==null){
     problems.push("Invalid or repeated row "+line);continue;
   }
   seen.add(id);
   const item=indexed.get(id);
   if(!item){problems.push(id+" · Missing in XML");continue}
   if(quantity(q)!==quantity(item.quantity))problems.push(id+" · Quantity "+q+" → "+item.quantity);
   if(cents(value)!==cents(item.net))problems.push(id+" · Net amount "+value+" → "+item.net);
 }
 for(const id of indexed.keys())if(!seen.has(id))problems.push(id+" · Missing in reference");
 out.textContent=problems.join("\n")||"IDs, quantities and net amounts agree. Check currency and units separately.";
};
