@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'MDM - Contact Management View'
@Metadata.allowExtensions: true
define root view entity ZCP_I_MDM_CONTACT
  as select from zcp_dummy_cont as Contact
  inner join zcp_dummy_bp as BP
    on Contact.bp_id = BP.bp_id
{
  key Contact.email        as Email,
      Contact.bp_id        as BpId,
      BP.company_name      as CompanyName,
      Contact.first_name   as FirstName,
      Contact.last_name    as LastName,
      Contact.is_active    as IsActive,
      Contact.is_mdm_admin as IsMdmAdmin,
      Contact.valid_to     as ValidTo,

      case
        when Contact.valid_to < $session.system_date then 'Expired'
        when Contact.is_active = 'X'                 then 'Active'
        else                                              'Inactive'
      end as AccessStatus,

      case
        when Contact.valid_to < $session.system_date then 1
        when Contact.is_active = 'X'                 then 3
        else                                              2
      end as AccessStatusCriticality
}
