" --- 1. Buffer Class (Local Class) ---
CLASS lcl_fav_buffer DEFINITION.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_fav_entry,
             equipment         TYPE zcp_t_eq_fav-equipment,
             validity_end_date TYPE zcp_t_eq_fav-validity_end_date,
             favorite          TYPE zcp_t_eq_fav-favorite,
             created_by        TYPE zcp_t_eq_fav-created_by,
             created_at        TYPE zcp_t_eq_fav-created_at,
             modified_by       TYPE zcp_t_eq_fav-modified_by,
             modified_at       TYPE zcp_t_eq_fav-modified_at,
             is_new            TYPE abap_bool,
           END OF ty_fav_entry.

    TYPES tt_fav_entry TYPE STANDARD TABLE OF ty_fav_entry WITH KEY equipment validity_end_date.

    CLASS-DATA gt_buffer TYPE tt_fav_entry.

    CLASS-METHODS add_or_update
      IMPORTING iv_equipment         TYPE zcp_t_eq_fav-equipment
                iv_validity_end_date TYPE zcp_t_eq_fav-validity_end_date
                iv_favorite          TYPE zcp_t_eq_fav-favorite
                iv_is_new            TYPE abap_bool
                iv_created_by        TYPE zcp_t_eq_fav-created_by OPTIONAL
                iv_created_at        TYPE zcp_t_eq_fav-created_at OPTIONAL.
ENDCLASS.

CLASS lcl_fav_buffer IMPLEMENTATION.
  METHOD add_or_update.
    DATA: lv_ts TYPE zcp_t_eq_fav-modified_at.
    GET TIME STAMP FIELD lv_ts.

    DATA(ls_entry) = VALUE ty_fav_entry(
      equipment         = iv_equipment
      validity_end_date = iv_validity_end_date
      favorite          = iv_favorite
      is_new            = iv_is_new
      created_by        = COND #( WHEN iv_is_new = abap_true THEN iv_created_by ELSE '' )
      created_at        = COND #( WHEN iv_is_new = abap_true THEN iv_created_at ELSE lv_ts )
      modified_by       = sy-uname
      modified_at       = lv_ts
    ).

    DELETE gt_buffer WHERE equipment         = iv_equipment
                       AND validity_end_date = iv_validity_end_date.
    INSERT ls_entry INTO TABLE gt_buffer.
  ENDMETHOD.
ENDCLASS.

" --- 2. Behavior Handler Implementation ---
CLASS lhc_ZCP_I_EQUIP DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR zcp_i_equip RESULT result.

    METHODS toggleFavorite FOR MODIFY
      IMPORTING keys FOR ACTION zcp_i_equip~toggleFavorite RESULT result.
ENDCLASS.

CLASS lhc_ZCP_I_EQUIP IMPLEMENTATION.
  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD toggleFavorite.
    READ ENTITIES OF zcp_i_equip IN LOCAL MODE
      ENTITY zcp_i_equip
      ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(equipments).

    LOOP AT equipments INTO DATA(ls_equipment).
      SELECT SINGLE favorite, created_by, created_at
        FROM zcp_t_eq_fav
        WHERE equipment         = @ls_equipment-equipment
          AND validity_end_date = @ls_equipment-validity_end_date
        INTO @DATA(ls_existing).

      IF sy-subrc = 0.
        DATA(lv_new_fav) = COND #( WHEN ls_existing-favorite = 'X' THEN '' ELSE 'X' ).
        lcl_fav_buffer=>add_or_update(
          iv_equipment         = ls_equipment-equipment
          iv_validity_end_date = ls_equipment-validity_end_date
          iv_favorite          = lv_new_fav
          iv_is_new            = abap_false
        ).
      ELSE.
        lcl_fav_buffer=>add_or_update(
          iv_equipment         = ls_equipment-equipment
          iv_validity_end_date = ls_equipment-validity_end_date
          iv_favorite          = 'X'
          iv_is_new            = abap_true
          iv_created_by        = sy-uname
        ).
      ENDIF.
    ENDLOOP.

    READ ENTITIES OF zcp_i_equip IN LOCAL MODE
      ENTITY zcp_i_equip
      ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(updated).

    result = VALUE #( FOR ls IN updated ( %tky = ls-%tky %param = ls ) ).
  ENDMETHOD.
ENDCLASS.

" --- 3. Behavior Saver Implementation ---
CLASS lsc_ZCP_I_EQUIP DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.

CLASS lsc_ZCP_I_EQUIP IMPLEMENTATION.
  METHOD save_modified.
    DATA: lt_insert TYPE TABLE OF zcp_t_eq_fav.

    LOOP AT lcl_fav_buffer=>gt_buffer INTO DATA(ls_buf).
      IF ls_buf-is_new = abap_true.
        " Removed client field from VALUE constructor
        APPEND VALUE zcp_t_eq_fav(
          equipment         = ls_buf-equipment
          validity_end_date = ls_buf-validity_end_date
          favorite          = ls_buf-favorite
          created_by        = ls_buf-created_by
          created_at        = ls_buf-created_at
          modified_by       = ls_buf-modified_by
          modified_at       = ls_buf-modified_at
        ) TO lt_insert.
      ELSE.

        UPDATE zcp_t_eq_fav SET
          favorite    = @ls_buf-favorite,
          modified_by = @ls_buf-modified_by,
          modified_at = @ls_buf-modified_at
        WHERE equipment         = @ls_buf-equipment
          AND validity_end_date = @ls_buf-validity_end_date.
      ENDIF.
    ENDLOOP.

    IF lt_insert IS NOT INITIAL.
      INSERT zcp_t_eq_fav FROM TABLE @lt_insert.
    ENDIF.

    CLEAR lcl_fav_buffer=>gt_buffer.
  ENDMETHOD.
ENDCLASS.
