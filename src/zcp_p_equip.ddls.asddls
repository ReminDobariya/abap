@EndUserText.label: 'Customer Portal Equipment Projection'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.allowExtensions: true
define root view entity ZCP_P_EQUIP
  provider contract transactional_query
  as projection on ZCP_I_EQUIP
{

      @EndUserText.label: 'Equipment'
  key equipment,

      @EndUserText.label: 'Valid To'
  key validity_end_date,

      @EndUserText.label: 'Equipment Name'
      equipment_name,

      @EndUserText.label: 'Technical Type'
      technical_type,

      @EndUserText.label: 'Manufacturer'
      manufacturer,

      @EndUserText.label: 'Gross Weight'
      gross_weight,

      @EndUserText.label: 'Weight Unit'
      weight_unit,

      @EndUserText.label: 'Maintenance Plant'
      maintenance_plant,

      @EndUserText.label: 'Sales Organization'
      sales_organization,

      @EndUserText.label: 'Construction Year'
      construction_year,

      @EndUserText.label: 'Construction Month'
      construction_month,

      IsFavorite,
      IsFavoriteLabel
}
