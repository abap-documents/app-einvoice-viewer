CLASS z2ui5_cl_einv_viewer DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES z2ui5_if_app.
    DATA mv_filter TYPE string.
    DATA mv_status TYPE string.
    DATA mv_type TYPE string.
    TYPES: BEGIN OF ty_row,
             item     TYPE string,
             quantity TYPE string,
             amount   TYPE string,
           END OF ty_row.
    DATA mt_items TYPE STANDARD TABLE OF ty_row WITH DEFAULT KEY.
    DATA mt_findings TYPE zabapdoc_cl_adoc_einv=>ty_t_finding.
    DATA mv_header TYPE string.
    DATA mv_seller TYPE string.
    DATA mv_buyer TYPE string.
    DATA mv_totals TYPE string.
    DATA mv_due TYPE string.
    DATA mv_unit TYPE string.
    DATA mv_xml TYPE string.
    DATA mv_upload TYPE string.
    DATA mv_filename TYPE string.

  PROTECTED SECTION.
    DATA client TYPE REF TO z2ui5_if_client.
    DATA raw TYPE xstring.
    " the invoice shown and all its findings
    DATA checked TYPE xstring.
    DATA findings TYPE zabapdoc_cl_adoc_einv=>ty_t_finding.

    METHODS example.
    METHODS invalid_example.
    METHODS refresh.
    METHODS filter_findings.
    METHODS review_pdf RETURNING VALUE(result) TYPE xstring.
    METHODS view_display.

    METHODS download
      IMPORTING
        content  TYPE xstring
        mime     TYPE string
        filename TYPE string.

    METHODS document_title
      IMPORTING type_code     TYPE string
      RETURNING VALUE(result) TYPE string.

    METHODS invoice_xml
      IMPORTING content       TYPE xstring
      RETURNING VALUE(result) TYPE xstring.
ENDCLASS.

CLASS z2ui5_cl_einv_viewer IMPLEMENTATION.
  METHOD z2ui5_if_app~main.
    me->client = client.
    DATA event TYPE string.
    event = client->get_event( ).
    TRY.
        IF client->check_on_init( ) IS NOT INITIAL OR event = `EXAMPLE`.
          example( ).
        ENDIF.
        IF event = `INVALID`.
          invalid_example( ).
        ENDIF.
        IF event = `UPLOAD`.
          IF strlen( mv_upload ) > 14000000.
            RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Choose a file smaller than 10 MB.`.
          ENDIF.
          raw = invoice_xml( z2ui5_cl_utk_util_context=>conv_get_xstring_by_data_uri( mv_upload ) ).
        ENDIF.
        " Downloads always use the current input, even without a prior preview.
        refresh( ).
        IF event = `REPORT`.
          download( content  = review_pdf( )
                    mime     = `application/pdf`
                    filename = `review.pdf` ).
        ENDIF.
        IF event = `XML`.
          download( content  = raw
                    mime     = `application/xml`
                    filename = `invoice.xml` ).
        ENDIF.
        " The filter narrows the displayed findings only, the report above has them all.
        filter_findings( ).
        DATA error TYPE REF TO cx_root.
      CATCH cx_root INTO error.
        mv_type = `Error`.
        mv_status = error->get_text( ).
        CLEAR: raw, checked, mv_header, mv_seller, mv_buyer, mv_due, mv_unit, mv_totals, mt_findings, mt_items, mv_xml.
    ENDTRY.
    CLEAR: mv_upload, mv_filename.
    view_display( ).
  ENDMETHOD.

  METHOD example.
    raw = zabapdoc_cl_adoc_einv=>write( invoice = zabapdoc_cl_adoc_einv_demo=>invoice( )
                                        profile = zabapdoc_cl_adoc_einv=>profiles-xrechnung ).
  ENDMETHOD.

  METHOD invalid_example.
    DATA sample TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    sample = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    FIELD-SYMBOLS <line> TYPE zabapdoc_cl_adoc_einv=>ty_s_line.
    READ TABLE sample-t_line INDEX 1 ASSIGNING <line>.
    IF sy-subrc = 0.
      CLEAR <line>-unit.
    ENDIF.
    raw = zabapdoc_cl_adoc_einv=>write( invoice = sample
                                        profile = zabapdoc_cl_adoc_einv=>profiles-xrechnung ).
  ENDMETHOD.

  METHOD filter_findings.
    IF mv_filter IS INITIAL.
      RETURN.
    ENDIF.
    DATA all LIKE mt_findings.
    all = mt_findings.
    CLEAR mt_findings.
    DATA finding LIKE LINE OF all.
    LOOP AT all INTO finding.
      IF |{ finding-severity } { finding-rule } { finding-term } { finding-path } { finding-text }| CS mv_filter.
        INSERT finding INTO TABLE mt_findings.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD review_pdf.
    DATA pdf TYPE REF TO zabapdoc_cl_adoc_pdf.
    pdf = zabapdoc_cl_adoc_pdf=>create( ).
    DATA layout TYPE REF TO zabapdoc_cl_adoc_pdf_layout.
    CREATE OBJECT layout TYPE zabapdoc_cl_adoc_pdf_layout EXPORTING PDF = pdf.
    layout->set_font( font = pdf->font( )
                      size = 10 ).
    layout->text( `Invoice review / abap-einvoice rules` )->text( mv_header )->text( mv_status )->text( mv_totals )->text( |Due { mv_due } { mv_unit }| ).
    DATA finding LIKE LINE OF mt_findings.
    LOOP AT mt_findings INTO finding.
      layout->text( |{ finding-severity } { finding-rule } { finding-term } { finding-path }| )->text( finding-text ).
    ENDLOOP.
    layout->finish( ).
    result = pdf->render( ).
  ENDMETHOD.

  METHOD document_title.
    CASE type_code.
      WHEN `81` OR `83` OR `261` OR `262` OR `296` OR `308` OR `381` OR `396` OR `420` OR `458` OR `532`.
        " the credit note types of EN 16931, UNTDID 1001
        result = `Credit note`.
      WHEN OTHERS.
        result = `Invoice`.
    ENDCASE.
  ENDMETHOD.

  METHOD refresh.
    IF raw IS NOT INITIAL AND raw = checked.
      " filter, download and Validate: the invoice is the one read before
      mt_findings = findings.
      RETURN.
    ENDIF.
    CLEAR: mt_items, mt_findings, checked.
    IF raw IS INITIAL.
      " after an upload that could not be read, or an empty file
      RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `No invoice is loaded. Open an XML or PDF file or choose Example.`.
    ENDIF.
    DATA invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    invoice = zabapdoc_cl_adoc_einv=>read( raw ).
    mt_findings = zabapdoc_cl_adoc_einv=>validate( raw ).
    TRY.
        mv_xml = z2ui5_cl_utk_util_context=>conv_get_string_by_xstring( raw ).
      CATCH z2ui5_cx_utk_util_error.
        " the reader follows the encoding the XML declares, this panel does not
        mv_xml = `The source is shown for UTF-8 files only. Invoice XML downloads the original file.`.
    ENDTRY.
    mv_header = |{ document_title( invoice-type_code ) } { invoice-number } / { invoice-issue_date DATE = ISO }|.
    mv_seller = invoice-seller-name.
    mv_buyer = invoice-buyer-name.
    mv_due = |{ invoice-totals-due DECIMALS = 2 }|.
    mv_unit = invoice-currency.
    mv_totals = |Net { invoice-totals-net_total DECIMALS = 2 } / VAT { invoice-totals-vat_total DECIMALS = 2 } / Gross { invoice-totals-gross_total DECIMALS = 2 } { invoice-currency }|.
    DATA item LIKE LINE OF invoice-t_line.
    LOOP AT invoice-t_line INTO item.
      DATA temp8 TYPE z2ui5_cl_einv_viewer=>ty_row.
      CLEAR temp8.
      temp8-item = |{ item-id }  { item-name }|.
      temp8-quantity = |{ item-quantity STYLE = SIMPLE } { item-unit }|.
      temp8-amount = |{ item-net_amount DECIMALS = 2 } { invoice-currency }|.
      INSERT temp8 INTO TABLE mt_items.
    ENDLOOP.
    DATA errors TYPE i.
    errors = 0.
    LOOP AT mt_findings TRANSPORTING NO FIELDS WHERE severity = `ERROR`.
      errors = errors + 1.
    ENDLOOP.
    DATA temp9 TYPE string.
    IF errors > 0.
      temp9 = `Error`.
    ELSEIF mt_findings IS NOT INITIAL.
      temp9 = `Warning`.
    ELSE.
      temp9 = `Success`.
    ENDIF.
    mv_type = temp9.
    mv_status = |{ lines( mt_items ) } items / { errors } errors / { lines( mt_findings ) - errors } warnings (abap-einvoice rules)|.
    checked = raw.
    findings = mt_findings.
  ENDMETHOD.

  METHOD download.
    DATA temp10 TYPE string_table.
    CLEAR temp10.
    DATA temp1 LIKE LINE OF temp10.
    temp1 = |data:{ mime };base64,{ z2ui5_cl_utk_util_context=>conv_encode_x_base64( content ) }|.
    INSERT temp1 INTO TABLE temp10.
    INSERT filename INTO TABLE temp10.
    client->follow_up_action( val   = z2ui5_if_client=>cs_event-download_b64_file
                              t_arg = temp10 ).
  ENDMETHOD.

  METHOD invoice_xml.
    " %PDF-
    IF xstrlen( content ) < 5 OR content(5) <> '255044462D'.
      result = content.
      RETURN.
    ENDIF.
    DATA attachments TYPE zabapdoc_cl_adoc_pdf_reader=>ty_t_attachment.
    attachments = zabapdoc_cl_adoc_pdf_reader=>attachments( content ).
    DATA attachment LIKE LINE OF attachments.
    LOOP AT attachments INTO attachment.
      TRY.
          zabapdoc_cl_adoc_einv=>read( attachment-content ).
        CATCH zabapdoc_cx_adoc_einv_error.
          CONTINUE.
      ENDTRY.
      IF result IS NOT INITIAL.
        RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Several invoices found. Open one XML file instead.`.
      ENDIF.
      result = attachment-content.
    ENDLOOP.
    IF result IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `No supported invoice XML found in this PDF.`.
    ENDIF.
  ENDMETHOD.

  METHOD view_display.
    DATA view TYPE REF TO z2ui5_cl_ui5_view_builder.
    view = z2ui5_cl_ui5_view_builder=>factory( )->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns` v = `sap.m`
        )->a( n = `xmlns:mvc` v = `sap.ui.core.mvc`
        )->a( n = `xmlns:l` v = `sap.ui.layout`
        )->a( n = `xmlns:z2ui5` v = `z2ui5.cc`
        )->a( n = `displayBlock` v = `true`
        )->a( n = `height` v = `100%` ).
    DATA page TYPE REF TO z2ui5_cl_ui5_view_builder.
    page = view->ele( `Page`
        )->a( n = `title` v = `E-Invoice Viewer`
        )->a( n = `showNavButton` b = client->check_app_prev_stack( )
        )->a( n = `navButtonPress` v = client->_event_nav_app_leave( ) ).
    DATA node TYPE REF TO z2ui5_cl_ui5_view_builder.
    node = page->ele( `subHeader` ).
    DATA bar TYPE REF TO z2ui5_cl_ui5_view_builder.
    bar = node->ele( `OverflowToolbar` ).
    bar->tag( `Button`
        )->a( n = `text` v = `Example`
        )->a( n = `press` v = client->_event( `EXAMPLE` )
        )->a( n = `icon` v = `sap-icon://education` ).
    bar->tag( n = `FileUploader` ns = `z2ui5`
        )->a( n = `value` v = client->_bind( mv_upload )
        )->a( n = `path` v = client->_bind( mv_filename )
        )->a( n = `buttonText` v = `Open XML or PDF`
        )->a( n = `buttonOnly` v = `true`
        )->a( n = `fileType` v = `xml,pdf`
        )->a( n = `checkDirectUpload` v = `true`
        )->a( n = `upload` v = client->_event( `UPLOAD` ) ).
    bar->tag( `Button`
        )->a( n = `text` v = `Invoice XML`
        )->a( n = `press` v = client->_event( `XML` )
        )->a( n = `icon` v = `sap-icon://download` ).
    bar->tag( `Button` )->a( n = `text` v = `Invalid example` )->a( n = `press` v = client->_event( `INVALID` ) ).
    bar->tag( `Button` )->a( n = `text` v = `Review PDF` )->a( n = `press` v = client->_event( `REPORT` ) ).
    bar->tag( `ToolbarSpacer` ).
    bar->tag( `Button`
        )->a( n = `text` v = `Validate`
        )->a( n = `press` v = client->_event( `RUN` )
        )->a( n = `icon` v = `sap-icon://refresh`
        )->a( n = `type` v = `Emphasized` ).
    bar->tag( `Link` )->a( n = `text` v = `Studio` )->a( n = `href` v = `https://abap-documents.github.io/app-document-studio/` )->a( n = `target` v = `_blank` ).
    bar->tag( `Link` )->a( n = `text` v = `Docs` )->a( n = `href` v = `https://abap-documents.github.io/docs/` )->a( n = `target` v = `_blank` ).
    bar->tag( `Link` )->a( n = `text` v = `Compare totals` )->a( n = `href` v = `https://abap-documents.github.io/app-einvoice-viewer/tools.html` )->a( n = `target` v = `_blank` ).
    DATA body TYPE REF TO z2ui5_cl_ui5_view_builder.
    body = page->ele( `VBox`
        )->a( n = `class` v = `sapUiResponsiveContentPadding` ).
    body->tag( `MessageStrip`
        )->a( n = `text` v = client->_bind( mv_status )
        )->a( n = `type` v = client->_bind( mv_type )
        )->a( n = `showIcon` v = `true`
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    DATA grid TYPE REF TO z2ui5_cl_ui5_view_builder.
    grid = body->ele( n = `Grid` ns = `l`
        )->a( n = `defaultSpan` v = `XL6 L6 M12 S12`
        )->a( n = `hSpacing` v = `1`
        )->a( n = `vSpacing` v = `1`
        )->a( n = `containerQuery` v = `true` ).
    DATA left TYPE REF TO z2ui5_cl_ui5_view_builder.
    left = grid->ele( `Panel`
        )->a( n = `headerText` v = `Document` ).
    DATA right TYPE REF TO z2ui5_cl_ui5_view_builder.
    right = grid->ele( `Panel`
        )->a( n = `headerText` v = `Validation findings` ).
    left->tag( `Title`
        )->a( n = `text` v = client->_bind( mv_header )
        )->a( n = `level` v = `H2`
        )->a( n = `wrapping` v = `true`
        )->a( n = `width` v = `100%` ).
    left->tag( `Label`
        )->a( n = `text` v = `Seller`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `Text`
        )->a( n = `text` v = client->_bind( mv_seller ) ).
    left->tag( `Label`
        )->a( n = `text` v = `Buyer`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `Text`
        )->a( n = `text` v = client->_bind( mv_buyer ) ).
    left->tag( `Label`
        )->a( n = `text` v = `Amount due`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `ObjectNumber`
        )->a( n = `number` v = client->_bind( mv_due )
        )->a( n = `unit` v = client->_bind( mv_unit ) ).
    left->tag( `Text`
        )->a( n = `text` v = client->_bind( mv_totals )
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    right->tag( `SearchField` )->a( n = `value` v = client->_bind( mv_filter ) )->a( n = `placeholder` v = `Severity, rule, term or path` )->a( n = `search` v = client->_event( `RUN` ) ).
    DATA list TYPE REF TO z2ui5_cl_ui5_view_builder.
    list = right->ele( `Table`
        )->a( n = `items` v = client->_bind( mt_findings )
        )->a( n = `noDataText` v = `No matching findings`
        )->a( n = `growing` v = `true`
        )->a( n = `growingThreshold` v = `30` ).
    node = list->ele( `columns` ).
    DATA cell TYPE REF TO z2ui5_cl_ui5_view_builder.
    cell = node->ele( `Column` ).
    cell->tag( `Text`
        )->a( n = `text` v = `Explanation` ).
    cell = node->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text`
        )->a( n = `text` v = `Rule` ).
    cell = node->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text`
        )->a( n = `text` v = `Field` ).
    node = list->ele( `items` ).
    cell = node->ele( `ColumnListItem` ).
    node = cell->ele( `cells` ).
    node->tag( `Text`
        )->a( n = `text` v = `{TEXT}` ).
    node->tag( `Text`
        )->a( n = `text` v = `{SEVERITY} / {RULE}` ).
    node->tag( `Text`
        )->a( n = `text` v = `{TERM} {PATH}` ).
    node = body->ele( `Panel`
        )->a( n = `headerText` v = `Line items` ).
    list = node->ele( `Table`
        )->a( n = `items` v = client->_bind( mt_items )
        )->a( n = `noDataText` v = `No entries`
        )->a( n = `growing` v = `true`
        )->a( n = `growingThreshold` v = `30` ).
    node = list->ele( `columns` ).
    cell = node->ele( `Column` ).
    cell->tag( `Text`
        )->a( n = `text` v = `Position` ).
    cell = node->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text`
        )->a( n = `text` v = `Quantity` ).
    cell = node->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text`
        )->a( n = `text` v = `Net amount` ).
    node = list->ele( `items` ).
    cell = node->ele( `ColumnListItem` ).
    node = cell->ele( `cells` ).
    node->tag( `Text`
        )->a( n = `text` v = `{ITEM}` ).
    node->tag( `Text`
        )->a( n = `text` v = `{QUANTITY}` ).
    node->tag( `Text`
        )->a( n = `text` v = `{AMOUNT}` ).
    node = body->ele( `Panel`
        )->a( n = `headerText` v = `Source XML`
        )->a( n = `expandable` v = `true`
        )->a( n = `expanded` v = `false` ).
    node->tag( `TextArea`
        )->a( n = `value` v = client->_bind( mv_xml )
        )->a( n = `rows` v = `14`
        )->a( n = `width` v = `100%`
        )->a( n = `editable` v = `false` ).

    client->view_display( view->stringify( ) ).
  ENDMETHOD.
ENDCLASS.
