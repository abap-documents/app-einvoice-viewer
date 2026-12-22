const el = id => document.getElementById(id);
function say(message) { el("status").textContent=message }
function download(name,data) {
 const a=document.createElement("a");
 a.download=name; a.href=URL.createObjectURL(new Blob([data]));
 a.click(); setTimeout(()=>URL.revokeObjectURL(a.href),10000);
}
let url,due;
el("pdf").onchange=async e=>{
 const file=e.target.files[0];el("view").src="about:blank";el("printed").value="";compare();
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
el("xml").onchange=async e=>{
 el("json").disabled=true;el("duplicate").textContent="";due=undefined;compare();el("source").value="";el("amount").textContent="No amount";
 const file=e.target.files[0];if(!file||file.size>10000000)return say("Choose XML under 10 MB.");
 const data=await file.text();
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
     name:valueOf(line,"Name"),quantity:valueOf(line,"InvoicedQuantity","CreditedQuantity","BilledQuantity"),
     net:valueOf(line,"LineExtensionAmount","LineTotalAmount")
   })))
 };
 if(invoice.id&&invoice.seller){
   const key=JSON.stringify([invoice.seller,invoice.id]);
   if(seen.has(key))el("duplicate").textContent="Possible duplicate — same supplier and invoice ID in this tab.";
   seen.add(key);
 }
 el("json").disabled=false;el("json").onclick=()=>download("invoice.json",JSON.stringify(invoice,null,2));
 el("source").value=data;say("");compare();
};
const seen=new Set();
el("read").onclick=async()=>{
 const file=el("pdf").files[0];
 let task;
 try{
  el("printed").value="";compare();
  if(!file||file.size>10000000)throw Error();
  const pdf=await import("./pdf.js");
  pdf.GlobalWorkerOptions.workerSrc=new URL("./pdf.worker.js",location.href).href;
  task=pdf.getDocument({data:new Uint8Array(await file.arrayBuffer()),isEvalSupported:false});
  task.onPassword=()=>task.destroy();
  const doc=await task.promise;
  if(doc.numPages>30)throw Error();
  const values=[];
  for(let i=1;i<=doc.numPages;i++){
   const content=await (await doc.getPage(i)).getTextContent();
   const text=content.items.map(x=>x.str).join(" ");
   for(const match of text.matchAll(/\b(?:amount due|zahlbetrag|zu zahlen)\s*[:=]?\s*(?:EUR|€)?\s*(-?(?:\d{1,3}(?:[.,]\d{3})+|\d+)[.,]\d{2})(?!\d)/gi)){
    const v=match[1];
    values.push(v.slice(0,-3).replace(/[.,]/g,"")+"."+v.slice(-2));
   }
  }
  if(values.length!==1||file!==el("pdf").files[0])throw Error();
  el("printed").value=values[0];compare();say("Check amount and currency against the original PDF.");
 }catch{say("No unique amount found. Use manual entry (10 MB, 30 pages, unencrypted PDF with text).")}
 finally{await task?.destroy()}
};
