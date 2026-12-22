CLASS ltcl_app DEFINITION DEFERRED.
CLASS z2ui5_cl_einv_viewer DEFINITION LOCAL FRIENDS ltcl_app.

CLASS ltcl_app DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS example FOR TESTING.
    METHODS missing_unit FOR TESTING.
ENDCLASS.

CLASS ltcl_app IMPLEMENTATION.
  METHOD example.
    DATA(app) = NEW z2ui5_cl_einv_viewer( ).
    app->example( ).
    app->mv_type = `Success`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_not_initial( app->mv_status ).
    cl_abap_unit_assert=>assert_not_initial( app->mt_items ).
    cl_abap_unit_assert=>assert_not_initial( app->mv_seller ).
    cl_abap_unit_assert=>assert_equals( act = app->invoice_xml( app->raw ) exp = app->raw ).
  ENDMETHOD.
  METHOD missing_unit.
    DATA(app) = NEW z2ui5_cl_einv_viewer( ).
    DATA(invoice) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR invoice-t_line[ 1 ]-unit.
    app->raw = zabapdoc_cl_adoc_einv=>write( invoice = invoice profile = zabapdoc_cl_adoc_einv=>profiles-xrechnung ).
    app->refresh( ).
    cl_abap_unit_assert=>assert_not_initial( app->mt_findings ).
  ENDMETHOD.
ENDCLASS.
