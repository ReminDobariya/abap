CLASS zcl_cp_onboarding_handler DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun. " To allow us to run it and test

    TYPES: BEGIN OF ty_result,
             exists_in_db TYPE abap_bool,
             message      TYPE string,
           END OF ty_result.

    METHODS check_registration
      IMPORTING iv_email       TYPE string
                iv_bp_number   TYPE string
      RETURNING VALUE(rs_info) TYPE ty_result.
ENDCLASS.

CLASS zcl_cp_onboarding_handler IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    " 1. Insert Dummy Data for Testing
    DELETE FROM zcp_dummy_bp.
    INSERT zcp_dummy_bp FROM TABLE @( VALUE #( ( client = sy-mandt bp_id = '1001' company_name = 'Siemens' ) ) ).

    " 2. Test the logic
    DATA(lo_check) = NEW zcl_cp_onboarding_handler( ).
    DATA(ls_res) = lo_check->check_registration( iv_email = 'test@siemens.com' iv_bp_number = '10' ).

    out->write( ls_res-message ).
  ENDMETHOD.

  METHOD check_registration.
    " Logic: Senior Devs check BP first, then Contact
    SELECT SINGLE FROM zcp_dummy_bp
      FIELDS bp_id
      WHERE bp_id = @iv_bp_number
      INTO @DATA(lv_bp).

    IF sy-subrc <> 0.
      rs_info-exists_in_db = abap_false.
      rs_info-message = 'Error: Business Partner Number does not exist in our system.'.
      RETURN.
    ENDIF.

    SELECT SINGLE FROM zcp_dummy_cont
      FIELDS email
      WHERE email = @iv_email
      INTO @DATA(lv_email).

    IF sy-subrc = 0.
      rs_info-exists_in_db = abap_true.
      rs_info-message = 'User exists. Presenting data to commit/correct.'.
    ELSE.
      rs_info-exists_in_db = abap_false.
      rs_info-message = 'New Contact Person. Redirecting to Registration Form.'.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
