CLASS zcl_cp_data_generator DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.

CLASS zcl_cp_data_generator IMPLEMENTATION.
  METHOD if_oo_adt_classrun~main.
    " Clean up
    DELETE FROM zcp_dummy_bp.
    DELETE FROM zcp_dummy_cont.
    DELETE FROM zcp_dummy_equip.

    INSERT zcp_dummy_bp FROM TABLE @( VALUE #(
  ( client = sy-mandt  bp_id = '1000001'  company_name = 'ABC Manufacturing GmbH' )
  ( client = sy-mandt  bp_id = '1000002'  company_name = 'XYZ Supplies AG' )
) ).

" 2. Insert mock Equipment
INSERT zcp_dummy_equip FROM TABLE @( VALUE #(
  ( client = sy-mandt  equipment_id = 'EQ-001'
    bp_id = '1000001'  equipment_name = 'Injection Machine X200'
    serial_number = 'DE-2021-001'  manufacturer = 'MEHTA'
    install_date = '20210601'  status = 'A' )
  ( client = sy-mandt  equipment_id = 'EQ-002'
    bp_id = '1000001'  equipment_name = 'Hydraulic Press H500'
    serial_number = 'DE-2022-015'  manufacturer = 'MEHTA'
    install_date = '20220301'  status = 'A' )
) ).
  ENDMETHOD.
ENDCLASS.
