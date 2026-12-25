# E-Invoice Viewer

[Open the browser demo](https://abap-documents.github.io/app-einvoice-viewer/) · No SAP login required. Reload to reset the example.

Upload a CII or UBL XML file, or a ZUGFeRD / Factur-X PDF with one
recognizable invoice attachment. Read the parties, line items and totals.
Review the rule, severity, business term and field path of each finding.
Download extracts the original XML bytes even for invoices with rule errors.
Validation uses abap-einvoice's rules. PDF appearance and PDF/A conformance
are outside this viewer. The XML overview is for UTF-8 files.

![Example screen](docs/example.png)

## Run in SAP

Install the following dependencies with abapGit, then this repository in its
own package. The links point to the revisions used for verification.

- [abap2UI5](https://github.com/abap2UI5/abap2UI5/tree/24a7703b76542c03cdf1b88826843f39f2b34adf)
- [ui-toolkit](https://github.com/abap2UI5-addons/ui-toolkit/tree/c5ce28796af47fb71d4bfbec6ece95b40ee49ef9)
- [abap-einvoice](https://github.com/abap-documents/abap-einvoice/tree/288297592800784e25571c2d1a8ca217858141eb)
- [abap-pdf](https://github.com/abap-documents/abap-pdf/tree/8d6cb3a72404c693c792ce91aa4be02f9ce516f6)

Open `?app_start=z2ui5_cl_einv_viewer` on your abap2UI5 endpoint.
Choose **Example** to replace the current work with the sample. Edits live
in the current app session. Download your work before leaving. Uploaded files
are processed on your ABAP system. Use trusted inputs only.

## Development

Run `npm ci` and `npm test` with Node.js 22 and Git. The scripts fetch
the revisions in [.github/upstream.json](.github/upstream.json) under
`.deps`, check Standard ABAP 7.50 syntax and UI5 controls, and run the
app's ABAP Unit tests on the transpiled framework. Run `npm run test:unit`
to repeat just the ABAP tests.

## Browser demo

The [PDF editor](https://github.com/abap-documents/app-pdf-form-editor) provides
the browser bootstrap and webpack configuration (MIT, see web/LICENSE).
The ABAP runs in the tab using an in-memory database. OpenUI5 loads from
its CDN. Use sample data and download any results before refreshing.

With Node.js 22 and Git installed, run the following from the repository root.

```sh
cd web
npm ci
npm run build
npx playwright install chromium
npm test
npm run serve
```

The build scripts, the webpack configuration and the browser entry of the page come from [`@abap-documents/tools`](https://github.com/abap-documents/.github/tree/main/tools/app), which both `package.json` files name by commit.

## Document tools

[Studio](https://abap-documents.github.io/app-document-studio/) · [Guides](https://abap-documents.github.io/docs/) · [Templates](https://github.com/abap-documents/templates)

The shared workflows check Standard ABAP 7.50 syntax, transpiled unit tests and Chromium. SAP runtime compatibility and physical output remain unverified.

Use Invalid example to inspect a missing unit. Search filters only the displayed findings. Review PDF includes the full report. [Compare totals](https://abap-documents.github.io/app-einvoice-viewer/tools.html) uses the printed amount you enter alongside the extracted XML.

### ABAP versions

The compatibility workflow checks Cloud syntax and rewrites a copy for Standard ABAP 7.02. Run `npm ci && npm run prepare:deps && npx adoc-app-compat` locally. Use the generated `702` branch with the corresponding [dependency revisions](.github/702.json) on older systems. Syntax checks do not verify SAP activation, UI5 runtime or platform-specific APIs.

Open this editor from a [Studio project](https://abap-documents.github.io/app-document-studio/projects.html) on the same origin. The editor consumes the transfer once in the same tab. Use synthetic data only. Return to Studio to change the source project.

Read labeled PDF totals locally, export structured XML data and flag repeated supplier references. [Tools](https://abap-documents.github.io/app-einvoice-viewer/tools.html)

## 0.3.0

Compare line IDs, quantities and net amounts in English or German. Return processed editor fields to the originating Studio project.

Use Preview or another editor action before choosing Return snapshot to Studio. The browser sends the latest processed field values back to the same tab, not an uploaded file. Save a project revision there. The standalone editor never creates a return transfer.

Use the comparison tool with reviewed ID, quantity and net amount rows. For a trusted scan install Poppler and Tesseract locally and run `python3 web/tools/ocr.py summary.pdf`. The helper prints proposed rows for Studio-style summaries. Review every row against the original before pasting. It does not infer currencies, units or missing rows. No OCR service receives your files.

## 0.4.0

Add a bilingual tools menu, navigation between editors and local text undo and redo.

Use Alt+M to open the menu. Alt+Z and Alt+Y step through the last 50 text input events on still-mounted fields. Re-rendered controls, files and server actions are outside that history. Process the edited data with Preview before returning to Studio. Menu links open separate tabs.
