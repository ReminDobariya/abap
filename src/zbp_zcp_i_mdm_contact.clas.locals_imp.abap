CLASS lhc_MdmContact DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR MdmContact RESULT result.

    METHODS deactivateUser FOR MODIFY
      IMPORTING keys FOR ACTION MdmContact~deactivateUser RESULT result.

    METHODS extendAccess FOR MODIFY
      IMPORTING keys FOR ACTION MdmContact~extendAccess RESULT result.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features
      FOR MdmContact RESULT result.

ENDCLASS.

CLASS lhc_MdmContact IMPLEMENTATION.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zcp_i_mdm_contact IN LOCAL MODE
      ENTITY MdmContact FIELDS ( IsActive ValidTo )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_contacts).

    result = VALUE #(
      FOR ct IN lt_contacts (
        %tky = ct-%tky
        " Extend Access: only available if expired or active
        %action-extendAccess  = if_abap_behv=>fc-o-enabled
        " Deactivate: only if currently active
        %action-deactivateUser = COND #(
          WHEN ct-IsActive <> 'X'
          THEN if_abap_behv=>fc-o-disabled
          ELSE if_abap_behv=>fc-o-enabled )
      )
    ).
  ENDMETHOD.

  METHOD extendAccess.
    " Read current data
    READ ENTITIES OF zcp_i_mdm_contact IN LOCAL MODE
      ENTITY MdmContact ALL FIELDS
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_contacts).

    " Extend valid_to by 365 days from today
    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).

    LOOP AT lt_contacts INTO DATA(ls_ct).
      DATA(lv_new_valid_to) = lv_today + 365.

      " Update valid_to and reactivate
      UPDATE zcp_dummy_cont
        SET valid_to  = @lv_new_valid_to,
            is_active = 'X'
        WHERE email  = @ls_ct-Email.

    ENDLOOP.

    " Return result
    READ ENTITIES OF zcp_i_mdm_contact IN LOCAL MODE
      ENTITY MdmContact ALL FIELDS
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).

    result = VALUE #(
      FOR ct IN lt_result ( %tky = ct-%tky %param = ct )
    ).
  ENDMETHOD.

  METHOD deactivateUser.
    READ ENTITIES OF zcp_i_mdm_contact IN LOCAL MODE
      ENTITY MdmContact ALL FIELDS
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_contacts).

    LOOP AT lt_contacts INTO DATA(ls_ct).
      UPDATE zcp_dummy_cont
        SET is_active = ' '
        WHERE email  = @ls_ct-Email.
    ENDLOOP.

    READ ENTITIES OF zcp_i_mdm_contact IN LOCAL MODE
      ENTITY MdmContact ALL FIELDS
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).

    result = VALUE #(
      FOR ct IN lt_result ( %tky = ct-%tky %param = ct )
    ).
  ENDMETHOD.
ENDCLASS.
