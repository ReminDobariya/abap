@EndUserText.label: 'Customer Portal Equipment Interface'
@AccessControl.authorizationCheck: #NOT_REQUIRED
define root view entity ZCP_I_EQUIP
  as select from zcp_equipment

  association [0..1] to zcp_t_eq_fav as _favorite on  $projection.equipment         = _favorite.equipment
                                                  and $projection.validity_end_date = _favorite.validity_end_date


{
  key equipment,
  key validity_end_date,

      equipment_name,
      technical_type,
      manufacturer,
      gross_weight,
      weight_unit,
      maintenance_plant,
      sales_organization,
      construction_year,
      construction_month,

      cast(
        case when _favorite.favorite = 'X' then 'X' else ' ' end as abap.char(1)
      ) as IsFavorite,

      cast(
        case when _favorite.favorite = 'X' then 'Yes' else 'No' end as abap.char(3)
      ) as IsFavoriteLabel,

      _favorite
}
