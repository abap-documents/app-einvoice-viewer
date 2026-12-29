// The browser demo runs the ABAP reader as JavaScript: an invoice of 1 MB takes minutes, and the page stands still meanwhile. The transfer of a PDF ends in an error between 6 and 9 MB.
function limit(event){
 const input=event.target,file=input.type==="file"&&input.files[0];
 if(!file||file.size<=(/\.pdf$/i.test(file.name)?5000000:500000))return;
 event.stopImmediatePropagation();input.value="";
 alert("The browser demo reads XML files up to 500 KB and PDF files up to 5 MB. "+file.name+" has "+Math.ceil(file.size/1000)+" KB. In SAP the limit is 10 MB.");
}
// the start of the app writes the document anew, which removes every listener; the same one is never added twice
setInterval(()=>addEventListener("change",limit,true),500);
