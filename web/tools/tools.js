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
 due=undefined;compare();el("source").value="";el("amount").textContent="No amount";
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
 el("source").value=data;say("");compare();
};