CLASS ltcl_app DEFINITION DEFERRED.
CLASS z2ui5_cl_einv_viewer DEFINITION LOCAL FRIENDS ltcl_app.

CLASS ltcl_app DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS example FOR TESTING.
    METHODS missing_unit FOR TESTING.
    METHODS no_invoice FOR TESTING.
    METHODS credit_note_types FOR TESTING.
    METHODS filter FOR TESTING RAISING cx_static_check.
    METHODS read_once FOR TESTING RAISING cx_static_check.
    METHODS review_pdf FOR TESTING RAISING cx_static_check.
    METHODS short_content FOR TESTING RAISING cx_static_check.
    METHODS xml_not_utf8 FOR TESTING RAISING cx_static_check.
    METHODS pdf_with_invoice FOR TESTING RAISING cx_static_check.
    METHODS pdf_without_invoice FOR TESTING RAISING cx_static_check.
    METHODS pdf_with_two_invoices FOR TESTING RAISING cx_static_check.
ENDCLASS.

CLASS ltcl_app IMPLEMENTATION.
  METHOD example.
    DATA app TYPE REF TO z2ui5_cl_einv_viewer.
    CREATE OBJECT app TYPE z2ui5_cl_einv_viewer.
    app->example( ).
    app->mv_type = `Success`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_not_initial( app->mv_status ).
    cl_abap_unit_assert=>assert_not_initial( app->mt_items ).
    cl_abap_unit_assert=>assert_not_initial( app->mv_seller ).
    cl_abap_unit_assert=>assert_equals( act = app->invoice_xml( app->raw ) exp = app->raw ).
  ENDMETHOD.

  METHOD missing_unit.
    DATA app TYPE REF TO z2ui5_cl_einv_viewer.
    CREATE OBJECT app TYPE z2ui5_cl_einv_viewer.
    app->invalid_example( ).
    app->refresh( ).
    cl_abap_unit_assert=>assert_not_initial( app->mt_findings ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_type
                                        exp = `Error` ).
  ENDMETHOD.

  METHOD no_invoice.
    " The state after an upload that could not be read: nothing is loaded.
    DATA app TYPE REF TO z2ui5_cl_einv_viewer.
    CREATE OBJECT app TYPE z2ui5_cl_einv_viewer.
    TRY.
        app->refresh( ).
        cl_abap_unit_assert=>fail( ).
        DATA error TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO error.
        cl_abap_unit_assert=>assert_equals( act = error->get_text( )
                                            exp = `No invoice is loaded. Open an XML or PDF file or choose Example.` ).
    ENDTRY.
  ENDMETHOD.

  METHOD credit_note_types.
    DATA app TYPE REF TO z2ui5_cl_einv_viewer.
    CREATE OBJECT app TYPE z2ui5_cl_einv_viewer.
    cl_abap_unit_assert=>assert_equals( act = app->document_title( `380` )
                                        exp = `Invoice` ).
    cl_abap_unit_assert=>assert_equals( act = app->document_title( `384` )
                                        exp = `Invoice` ).
    cl_abap_unit_assert=>assert_equals( act = app->document_title( `381` )
                                        exp = `Credit note` ).
    " a self-billed and a factored credit note
    cl_abap_unit_assert=>assert_equals( act = app->document_title( `261` )
                                        exp = `Credit note` ).
    cl_abap_unit_assert=>assert_equals( act = app->document_title( `396` )
                                        exp = `Credit note` ).
  ENDMETHOD.

  METHOD filter.
    DATA app TYPE REF TO z2ui5_cl_einv_viewer.
    CREATE OBJECT app TYPE z2ui5_cl_einv_viewer.
    DATA temp1 TYPE zabapdoc_cl_adoc_einv=>ty_t_finding.
    CLEAR temp1.
    DATA temp2 LIKE LINE OF temp1.
    temp2-severity = `ERROR`.
    temp2-rule = `BR-23`.
    temp2-text = `No unit`.
    INSERT temp2 INTO TABLE temp1.
    temp2-severity = `WARNING`.
    temp2-rule = `BR-DE-21`.
    temp2-text = `No profile`.
    INSERT temp2 INTO TABLE temp1.
    temp2-severity = `ERROR`.
    temp2-rule = `BR-01`.
    temp2-text = `No guideline`.
    INSERT temp2 INTO TABLE temp1.
    app->mt_findings = temp1.
    app->filter_findings( ).
    cl_abap_unit_assert=>assert_equals( act = lines( app->mt_findings )
                                        exp = 3 ).
    app->mv_filter = `error`.
    app->filter_findings( ).
    cl_abap_unit_assert=>assert_equals( act = lines( app->mt_findings )
                                        exp = 2 ).
    app->mv_filter = `br-01`.
    app->filter_findings( ).
    cl_abap_unit_assert=>assert_equals( act = lines( app->mt_findings )
                                        exp = 1 ).
    app->mv_filter = `nothing like that`.
    app->filter_findings( ).
    cl_abap_unit_assert=>assert_initial( app->mt_findings ).
  ENDMETHOD.

  METHOD read_once.
    " a filter narrows the list for one roundtrip, the next one has all findings again without reading the file anew
    DATA app TYPE REF TO z2ui5_cl_einv_viewer.
    CREATE OBJECT app TYPE z2ui5_cl_einv_viewer.
    app->invalid_example( ).
    app->refresh( ).
    DATA all LIKE app->mt_findings.
    all = app->mt_findings.
    cl_abap_unit_assert=>assert_not_initial( all ).
    app->mv_filter = `nothing like that`.
    app->filter_findings( ).
    cl_abap_unit_assert=>assert_initial( app->mt_findings ).
    app->mv_header = `kept`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mt_findings
                                        exp = all ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_header
                                        exp = `kept` ).
    " another invoice is read
    app->example( ).
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_type
                                        exp = `Success` ).
    cl_abap_unit_assert=>assert_differs( act = app->mv_header
                                         exp = `kept` ).
  ENDMETHOD.

  METHOD review_pdf.
    DATA app TYPE REF TO z2ui5_cl_einv_viewer.
    CREATE OBJECT app TYPE z2ui5_cl_einv_viewer.
    app->invalid_example( ).
    app->refresh( ).
    DATA pdf TYPE xstring.
    pdf = app->review_pdf( ).
    DATA temp3 TYPE string.
    temp3 = pdf(5).
    cl_abap_unit_assert=>assert_equals( act = temp3
                                        exp = `255044462D` ).
  ENDMETHOD.

  METHOD short_content.
    " shorter than the PDF signature: handed on for the XML reader to report
    DATA app TYPE REF TO z2ui5_cl_einv_viewer.
    CREATE OBJECT app TYPE z2ui5_cl_einv_viewer.
    DATA temp4 TYPE xstring.
    temp4 = `2550`.
    DATA short LIKE temp4.
    short = temp4.
    cl_abap_unit_assert=>assert_equals( act = app->invoice_xml( short )
                                        exp = short ).
    DATA temp5 TYPE xstring.
    CLEAR temp5.
    cl_abap_unit_assert=>assert_initial( app->invoice_xml( temp5 ) ).
  ENDMETHOD.

  METHOD xml_not_utf8.
    " a name with an umlaut in ISO-8859-1: the invoice is read, only its source is not shown
    DATA app TYPE REF TO z2ui5_cl_einv_viewer.
    CREATE OBJECT app TYPE z2ui5_cl_einv_viewer.
    app->example( ).
    DATA temp6 TYPE string.
    temp6 = app->raw.
    DATA hex LIKE temp6.
    hex = temp6.
    REPLACE FIRST OCCURRENCE OF `5554462D38` IN hex WITH `49534F2D383835392D31`.
    cl_abap_unit_assert=>assert_subrc( ).
    REPLACE FIRST OCCURRENCE OF `3C2F72616D3A4E616D653E` IN hex WITH `FC3C2F72616D3A4E616D653E`.
    cl_abap_unit_assert=>assert_subrc( ).
    app->raw = hex.
    app->refresh( ).
    cl_abap_unit_assert=>assert_not_initial( app->mt_items ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_xml
                                         exp = `*UTF-8 files only*` ).
  ENDMETHOD.

  METHOD pdf_with_invoice.
    DATA app TYPE REF TO z2ui5_cl_einv_viewer.
    CREATE OBJECT app TYPE z2ui5_cl_einv_viewer.
    app->example( ).
    DATA pdf TYPE REF TO zabapdoc_cl_adoc_pdf.
    pdf = zabapdoc_cl_adoc_pdf=>create( ).
    pdf->add_page( ).
    DATA temp7 TYPE xstring.
    temp7 = `4869`.
    pdf->attach( name    = `note.txt`
                 content = temp7
                 mime    = `text/plain` ).
    pdf->attach( name    = `factur-x.xml`
                 content = app->raw
                 mime    = `text/xml` ).
    cl_abap_unit_assert=>assert_equals( act = app->invoice_xml( pdf->render( ) )
                                        exp = app->raw ).
  ENDMETHOD.

  METHOD pdf_without_invoice.
    DATA app TYPE REF TO z2ui5_cl_einv_viewer.
    CREATE OBJECT app TYPE z2ui5_cl_einv_viewer.
    DATA pdf TYPE REF TO zabapdoc_cl_adoc_pdf.
    pdf = zabapdoc_cl_adoc_pdf=>create( ).
    pdf->add_page( ).
    TRY.
        app->invoice_xml( pdf->render( ) ).
        cl_abap_unit_assert=>fail( ).
        DATA error TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO error.
        cl_abap_unit_assert=>assert_equals( act = error->get_text( )
                                            exp = `No supported invoice XML found in this PDF.` ).
    ENDTRY.
  ENDMETHOD.

  METHOD pdf_with_two_invoices.
    DATA app TYPE REF TO z2ui5_cl_einv_viewer.
    CREATE OBJECT app TYPE z2ui5_cl_einv_viewer.
    app->example( ).
    DATA pdf TYPE REF TO zabapdoc_cl_adoc_pdf.
    pdf = zabapdoc_cl_adoc_pdf=>create( ).
    pdf->add_page( ).
    pdf->attach( name    = `first.xml`
                 content = app->raw
                 mime    = `text/xml` ).
    pdf->attach( name    = `second.xml`
                 content = app->raw
                 mime    = `text/xml` ).
    TRY.
        app->invoice_xml( pdf->render( ) ).
        cl_abap_unit_assert=>fail( ).
        DATA error TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO error.
        cl_abap_unit_assert=>assert_equals( act = error->get_text( )
                                            exp = `Several invoices found. Open one XML file instead.` ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
