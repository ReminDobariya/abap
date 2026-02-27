@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Get BP for logged-in user'
define view entity ZCP_GET_USER_BP
  as select from zcp_dummy_cont
{
  email      as user_email,
  bp_id      as business_partner,
  is_active  as is_active,
  valid_to   as valid_to
}
where
//  In real system: $session.user = email
//  In BTP trial: you manually test with SE16N / test users
  is_active = 'X'
