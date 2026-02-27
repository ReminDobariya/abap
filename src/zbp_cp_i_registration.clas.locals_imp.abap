CLASS lsc_zcp_i_registration DEFINITION
  INHERITING FROM cl_abap_behavior_saver.

  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.

ENDCLASS.

CLASS lsc_zcp_i_registration IMPLEMENTATION.
  METHOD save_modified.
    IF update-registration IS NOT INITIAL.

      " Read the full buffer
      READ ENTITIES OF ZCP_I_Registration IN LOCAL MODE
        ENTITY Registration ALL FIELDS
        WITH CORRESPONDING #( update-registration )
        RESULT DATA(lt_registrations).

      " -------------------------------------------------------
      " APPROVAL LOGIC
      " -------------------------------------------------------
      LOOP AT lt_registrations INTO DATA(ls_reg)
        WHERE Status = 'A'.

        " Check if this is the FIRST approved contact for this BP
        " If yes → they become MDM Admin
        SELECT COUNT(*) FROM zcp_dummy_cont
          WHERE bp_id    = @ls_reg-BpNumber
          AND   is_active = 'X'
          INTO @DATA(lv_existing_count).

        DATA(lv_is_admin) = COND abap_bool(
          WHEN lv_existing_count = 0 THEN abap_true
          ELSE abap_false ).

        " Calculate valid_to = today + 365 days (simulates O365 1 year expiry)
        DATA(lv_valid_to) = cl_abap_context_info=>get_system_date( ) + 365.

        " Upsert into contact table
        MODIFY zcp_dummy_cont FROM @( VALUE #(
          client       = sy-mandt
          email        = ls_reg-Email
          bp_id        = ls_reg-BpNumber
          first_name   = ls_reg-FirstName
          last_name    = ls_reg-LastName
          is_active    = 'X'
          is_mdm_admin = lv_is_admin
          created_at   = ls_reg-CreatedAt
          valid_to     = lv_valid_to
        ) ).

        " Also update approved_by and approved_at in the request table
        " Also update approved_by and approved_at in the request table
        TRY.
            UPDATE zcp_reg_request SET
              approved_by = @sy-uname,
              approved_at = @( cl_abap_tstmp=>utclong2tstmp( utclong = utclong_current( ) ) )
              WHERE request_id = @ls_reg-requestid. " Client removed
          CATCH cx_sy_conversion_no_date_time.
            " handle exception
        ENDTRY.

      ENDLOOP.

      " -------------------------------------------------------
      " REJECTION LOGIC
      " -------------------------------------------------------
      DATA lt_delete_contacts TYPE STANDARD TABLE OF zcp_dummy_cont
        WITH EMPTY KEY.

      lt_delete_contacts = VALUE #(
        FOR reg IN lt_registrations WHERE ( Status = 'R' )
        ( client = sy-mandt
          email  = reg-Email ) ).

      IF lt_delete_contacts IS NOT INITIAL.
        DELETE zcp_dummy_cont FROM TABLE @lt_delete_contacts.
      ENDIF.

    ENDIF.
  ENDMETHOD.

ENDCLASS.


CLASS lhc_Registration DEFINITION
  INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features
      FOR Registration RESULT result.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations
      FOR Registration RESULT result.

    METHODS approveRequest FOR MODIFY
      IMPORTING keys   FOR ACTION Registration~approveRequest
      RESULT    result.

    METHODS rejectRequest FOR MODIFY
      IMPORTING keys   FOR ACTION Registration~rejectRequest
      RESULT    result.

    METHODS validateBP FOR VALIDATE ON SAVE
      IMPORTING keys FOR Registration~validateBP.

    METHODS validateEmail FOR VALIDATE ON SAVE
      IMPORTING keys FOR Registration~validateEmail.

    METHODS setInitialStatus FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Registration~setInitialStatus.

ENDCLASS.

CLASS lhc_Registration IMPLEMENTATION.

  METHOD get_instance_features.
    READ ENTITIES OF ZCP_I_Registration IN LOCAL MODE
      ENTITY Registration FIELDS ( Status )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_registrations).

    result = VALUE #(
      FOR reg IN lt_registrations (
        %tky = reg-%tky
        " Approve button: disabled if already Approved
        %action-approveRequest = COND #(
          WHEN reg-Status = 'A'
          THEN if_abap_behv=>fc-o-disabled
          ELSE if_abap_behv=>fc-o-enabled )
        " Reject button: disabled if already Rejected
        %action-rejectRequest  = COND #(
          WHEN reg-Status = 'R'
          THEN if_abap_behv=>fc-o-disabled
          ELSE if_abap_behv=>fc-o-enabled )
      )
    ).
  ENDMETHOD.

  METHOD get_instance_authorizations.
    " Future: restrict approve/reject to MEHTA admin users only
    " For now: open
  ENDMETHOD.

  METHOD approveRequest.
    " Update buffer status to Approved
    MODIFY ENTITIES OF ZCP_I_Registration IN LOCAL MODE
      ENTITY Registration
      UPDATE FIELDS ( Status )
      WITH VALUE #(
        FOR key IN keys (
          %tky   = key-%tky
          Status = 'A'
        )
      )
      FAILED failed
      REPORTED reported.

    " Return updated record to UI
    READ ENTITIES OF ZCP_I_Registration IN LOCAL MODE
      ENTITY Registration ALL FIELDS
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_registrations).

    result = VALUE #(
      FOR reg IN lt_registrations (
        %tky   = reg-%tky
        %param = reg
      )
    ).
  ENDMETHOD.

  METHOD rejectRequest.
    " Update buffer status to Rejected
    MODIFY ENTITIES OF ZCP_I_Registration IN LOCAL MODE
      ENTITY Registration
      UPDATE FIELDS ( Status )
      WITH VALUE #(
        FOR key IN keys (
          %tky   = key-%tky
          Status = 'R'
        )
      )
      FAILED failed
      REPORTED reported.

    " Return updated record to UI
    READ ENTITIES OF ZCP_I_Registration IN LOCAL MODE
      ENTITY Registration ALL FIELDS
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_registrations).

    result = VALUE #(
      FOR reg IN lt_registrations (
        %tky   = reg-%tky
        %param = reg
      )
    ).
  ENDMETHOD.

  METHOD validateEmail.
    READ ENTITIES OF ZCP_I_Registration IN LOCAL MODE
      ENTITY Registration
      FIELDS ( Email )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_registrations).

    LOOP AT lt_registrations INTO DATA(ls_reg).

      " Check 1: Already a portal user?
      SELECT SINGLE FROM zcp_dummy_cont
        FIELDS email
        WHERE email     = @ls_reg-Email
        AND   is_active = 'X'
        INTO @DATA(lv_email).

      IF sy-subrc = 0.
        APPEND VALUE #( %tky = ls_reg-%tky ) TO failed-registration.
        APPEND VALUE #(
          %tky          = ls_reg-%tky
          %msg          = new_message_with_text(
                            severity = if_abap_behv_message=>severity-error
                            text     = 'This email is already registered as a portal user.' )
          %element-email = if_abap_behv=>mk-on
        ) TO reported-registration.
        CONTINUE.
      ENDIF.

      " Check 2: Already has a PENDING request?
      SELECT SINGLE FROM zcp_reg_request
        FIELDS email
        WHERE email  = @ls_reg-Email
        AND   status = 'N'
        INTO @DATA(lv_pending).

      IF sy-subrc = 0.
        APPEND VALUE #( %tky = ls_reg-%tky ) TO failed-registration.
        APPEND VALUE #(
          %tky           = ls_reg-%tky
          %msg           = new_message_with_text(
                             severity = if_abap_behv_message=>severity-error
                             text     = 'A pending registration request already exists for this email.' )
          %element-email = if_abap_behv=>mk-on
        ) TO reported-registration.
      ENDIF.

    ENDLOOP.
  ENDMETHOD.

  METHOD validateBP.
    READ ENTITIES OF ZCP_I_Registration IN LOCAL MODE
      ENTITY Registration
      FIELDS ( BpNumber )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_registrations).

    LOOP AT lt_registrations INTO DATA(ls_reg).
      SELECT SINGLE FROM zcp_dummy_bp
        FIELDS bp_id
        WHERE bp_id = @ls_reg-BpNumber
        INTO @DATA(lv_bp).

      IF sy-subrc <> 0.
        APPEND VALUE #( %tky = ls_reg-%tky ) TO failed-registration.
        APPEND VALUE #(
          %tky              = ls_reg-%tky
          %msg              = new_message_with_text(
                                severity = if_abap_behv_message=>severity-error
                                text     = 'Business Partner number not found in system.' )
          %element-bpnumber = if_abap_behv=>mk-on
        ) TO reported-registration.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD setInitialStatus.
    READ ENTITIES OF ZCP_I_Registration IN LOCAL MODE
      ENTITY Registration
      FIELDS ( Status )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_registrations).

    DELETE lt_registrations WHERE Status IS NOT INITIAL.

    IF lt_registrations IS NOT INITIAL.
      MODIFY ENTITIES OF ZCP_I_Registration IN LOCAL MODE
        ENTITY Registration
        UPDATE FIELDS ( Status )
        WITH VALUE #(
          FOR reg IN lt_registrations (
            %tky   = reg-%tky
            Status = 'N'
          )
        )
        REPORTED DATA(lt_reported).

      reported = CORRESPONDING #( DEEP lt_reported ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.
