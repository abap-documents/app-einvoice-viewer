import {chromium} from "playwright";
import {serve} from "@abap-documents/tools/tools/app/serve.mjs";
import assert from "node:assert/strict";
import fs from "node:fs/promises";

const server = process.env.DEMO_URL ? null : await serve(0);
const url = process.env.DEMO_URL || "http://127.0.0.1:" + server.address().port + "/app-einvoice-viewer/";
let browser, page;
try {
  browser = await chromium.launch();
  page = await browser.newPage({viewport: {width: 1600, height: 1000}});
  const failures = [];
  page.on("pageerror", error => failures.push(error.message));
  page.on("console", msg => {
    if (msg.type() === "error") console.error(msg.text().slice(0, 400));
  });
  page.on("request", req => {
    if (req.method() === "POST") failures.push("Unexpected network POST " + req.url());
  });
  const click = name => page.getByRole("button", {name, exact: true}).first().click();
  const visible = text => page.getByText(text, {exact: false}).first().waitFor({timeout: 90000});
  await page.goto(url, {waitUntil: "domcontentloaded"});
  await visible("3 items / 0 errors");

  const [file] = await Promise.all([page.waitForEvent("download"), click("Invoice XML")]);
  assert.equal(file.suggestedFilename(), "invoice.xml");
  const content = await fs.readFile(await file.path());
  assert.ok(content.includes("Invoice"), "Unexpected export content");
  const [report]=await Promise.all([page.waitForEvent("download"),click("Review PDF")]);
  assert.ok((await fs.readFile(await report.path())).includes("%PDF"));
  // the page would stand still for minutes: an XML file over 500 KB or a PDF over 5 MB is refused before it is read
  for(const [name,size] of [["big.xml",600000],["big.pdf",6000000]]){
    const asked=page.waitForEvent("dialog").then(async dialog=>{const text=dialog.message();await dialog.accept();return text});
    await page.locator("input[type=file]").first().setInputFiles({name,mimeType:"",buffer:Buffer.alloc(size,32)});
    assert.equal(await asked,"The browser demo reads XML files up to 500 KB and PDF files up to 5 MB. "+name+" has "+size/1000+" KB. In SAP the limit is 10 MB.");
  }
  await visible("3 items / 0 errors");
  await click("Invalid example");
  await page.getByText(/3 items . [1-9]/).first().waitFor();
  await page.goto(url+"tools.html");
  await page.setInputFiles("#xml",{name:"invoice.xml",mimeType:"application/xml",buffer:content});
  await page.locator("#amount").filter({hasText:"XML ·"}).waitFor();
  const due=/[\d.]+/.exec(await page.locator("#amount").innerText())[0];
  await page.fill("#printed",due);
  assert.match(await page.locator("#diff").innerText(),/Amounts match/);
  await page.fill("#printed","1"+due);
  assert.match(await page.locator("#diff").innerText(),/Printed minus XML/);
  await page.fill("#reference","1;2;450.00");
  await click("Compare lines");
  assert.match(await page.locator("#result").innerText(),/Net amount|Missing/);
  // Without a connection the PDF reader is missing, not the amount, and the next try works.
  const print='BT /F1 12 Tf 50 700 Td (Amount due: 12.50) Tj ET';
  const pdf={name:"print.pdf",mimeType:"application/pdf",buffer:Buffer.from(`%PDF-1.4
1 0 obj <</Type/Catalog/Pages 2 0 R>> endobj
2 0 obj <</Type/Pages/Kids[3 0 R]/Count 1>> endobj
3 0 obj <</Type/Page/Parent 2 0 R/MediaBox[0 0 595 842]/Contents 4 0 R/Resources<</Font<</F1 5 0 R>>>>>> endobj
4 0 obj <</Length ${print.length}>> stream
${print}
endstream endobj
5 0 obj <</Type/Font/Subtype/Type1/BaseFont/Helvetica>> endobj
trailer <</Root 1 0 R>>
`)};
  await page.setInputFiles("#pdf",pdf);
  await page.context().setOffline(true);await page.click("#read");
  await page.getByText("The PDF reader could not be loaded. Check the connection and try again.",{exact:true}).waitFor({timeout:9000});
  await page.context().setOffline(false);await page.click("#read");
  await page.waitForFunction(()=>document.querySelector("#printed").value==="12.50",null,{timeout:9000});
  // An XML file is read in the encoding it names: two suppliers stay two suppliers.
  const latin=name=>Buffer.from('<?xml version="1.0" encoding="ISO-8859-1"?><Invoice xmlns:a="a" xmlns:b="b"><b:ID>1</b:ID><a:AccountingSupplierParty><b:Name>'+name+'</b:Name></a:AccountingSupplierParty><a:LegalMonetaryTotal><b:PayableAmount currencyID="EUR">1.00</b:PayableAmount></a:LegalMonetaryTotal></Invoice>',"latin1");
  for(const name of ["M\u00fcller","M\u00f6ller"]){
    await page.setInputFiles("#xml",{name:"latin.xml",mimeType:"application/xml",buffer:latin(name)});
    await page.waitForFunction(name=>document.querySelector("#source").value.includes(">"+name+"<"),name);
    assert.equal(await page.locator("#duplicate").innerText(),"");
  }
  await page.setInputFiles("#xml",[]);
  await page.setInputFiles("#xml",{name:"latin.xml",mimeType:"application/xml",buffer:latin("M\u00fcller")});
  await page.getByText("Possible duplicate",{exact:false}).waitFor();
  await page.evaluate(app => sessionStorage.setItem("adoc.transfer." + app, JSON.stringify({
    project: {name: "Smoke"}, title: "Smoke", buyer: "Example", number: "42", rows: "Pump;2;", source: "Hello", until: Date.now()+60000
  })), "z2ui5_cl_einv_viewer");
  await page.goto(url, {waitUntil: "domcontentloaded"});
  await page.getByText("Return snapshot to Studio", {exact:true}).waitFor({timeout:90000});
  await page.getByText('Tools · Alt+M',{exact:true}).waitFor();
  await page.keyboard.press('Alt+m');
  await page.locator('details[open] nav a[href="/app-branding-editor/"]').waitFor();
  await page.keyboard.press('Alt+m');
  assert.deepEqual(failures, []);
  console.log(url, file.suggestedFilename(), content.length, "bytes");
} catch (error) {
  console.error(await page?.locator("body").innerText({timeout: 3000}).catch(() => ""));
  throw error;
} finally {
  await browser?.close();
  server?.close();
}
