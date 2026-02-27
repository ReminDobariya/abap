@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Customer Equipment View'
define root view entity ZCP_I_CUSTOMER_EQUIP
  as select from zcp_dummy_equip as Equip
  inner join ZCP_GET_USER_BP as UserBP
    on Equip.bp_id = UserBP.business_partner
{
  key Equip.equipment_id   as EquipmentId,
      Equip.bp_id          as BusinessPartner,
      Equip.equipment_name as EquipmentName,
      Equip.serial_number  as SerialNumber,
      Equip.manufacturer   as Manufacturer,
      Equip.install_date   as InstallDate,
      Equip.status         as Status,
      case Equip.status
        when 'A' then 'Active'
        when 'I' then 'Inactive'
        else 'Unknown'
      end as StatusText
}
