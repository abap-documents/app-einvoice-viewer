# Changes

## 0.6.1

An invoice is read and checked once. Validate, the filter and both downloads read the whole file again each time, which took as long as opening it.

The browser demo refuses an XML file over 500 KB or a PDF over 5 MB and says why. The page stood still for minutes, because the XML reader runs as JavaScript there, and a PDF of 9 MB ended in "Maximum call stack size exceeded". The limit in SAP stays at 10 MB.

Compare totals reads an XML file in the encoding the file names. An invoice in ISO-8859-1 lost its umlauts, also in the JSON download, and two suppliers such as "Müller" and "Möller" with the same invoice number were reported as a possible duplicate.

The PDF reading on the tools page says when its reader could not be loaded, and works on the next try. Without a connection it reported "No unique amount found", and it stayed that way until the page was opened again.

Built with abap-einvoice 0.7.1 and abap-pdf 0.11.1.

## 0.6.0

English only. The line comparison on the tools page reports in English and has no language selection, its heading is "Invoice lines", and the tools menu has no language button and no German texts. Its HTML link opens the email frame of the Text Block Editor.

The PDF reading on the tools page finds the printed amount by the label "Amount due" only. It no longer reads the German labels; enter the amount by hand for such a PDF.

Validate, Review PDF and the filter say "No invoice is loaded. Open an XML or PDF file or choose Example." when nothing is loaded - after an upload that could not be read, or for an empty file. They reported "XML_READER_ERROR - the document is not well-formed XML ... BOM / charset detection failed" for a document that was not there.

The tools package is taken at the commit where the menu also opens with the Option key of a Mac (Option+M, Z and Y arrive there as µ, Ω and ¥), where `adoc-app-deps` stops when `package.json` and `web/package.json` name it at different commits, and where the unit tests no longer run the copy of `src` a page build left in `.deps`.

Built with abap-einvoice 0.7.0: invoices with white space around their values, UBL dates with a time zone and notes between two hashes are read as they are. The PDF reader of abap-pdf 0.11.0 also opens attachments in ASCII85 or hex.

An invoice in another encoding than UTF-8 is read and validated. It was refused with "INVALID_UTF8 - the bytes are no valid UTF-8" because its source could not be shown; now only the Source XML panel says so, and Invoice XML downloads the original file.

The header names every credit note type of EN 16931 a credit note, a self-billed (261) or factored (396) one too. It read "Invoice" for all of them but 381.

The check reports more: an impossible month, a UBL invoice with the type of a credit note, a required number that is missing. VATEX codes in lower case are accepted.

## 0.5.0

Add an explicit return option for the most recently rendered invoice.xml in a Studio session. Use Preview first. The ordinary snapshot stays available without the file.

## 0.4.0

Add a bilingual tools menu, navigation between editors and local text undo and redo.

## 0.3.1

Mount the Studio return button after UI5 document replacement. Check the button after a project transfer in Chromium.

## 0.3.0

Compare line IDs, quantities and net amounts in English or German. Return processed editor fields to the originating Studio project.

## 0.2.0

Accept temporary project data from Document Studio in the same browser tab.

Read labeled PDF totals locally, export structured XML data and flag repeated supplier references. [Tools](https://abap-documents.github.io/app-einvoice-viewer/tools.html)
