@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Registration View'
@Metadata.allowExtensions: true
define root view entity ZCP_I_Registration
  as select from zcp_reg_request
{
  key request_id  as RequestId,
      email       as Email,
      bp_number   as BpNumber,
      first_name  as FirstName,
      last_name   as LastName,
      status      as Status,

      case status
        when 'N' then 'Pending Approval'
        when 'A' then 'Approved'
        when 'R' then 'Rejected'
        else 'Unknown'
      end as StatusText,

      case status
        when 'A' then 3
        when 'R' then 1
        when 'N' then 2
        else 0
      end as StatusCriticality,

      approved_by  as ApprovedBy,
      approved_at  as ApprovedAt,

      @Semantics.systemDateTime.createdAt: true
      created_at   as CreatedAt
}
