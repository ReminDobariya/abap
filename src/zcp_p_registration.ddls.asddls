@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Projection view - Registration'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZCP_P_REGISTRATION as select from ZCP_I_Registration
{
    @EndUserText.label: 'RequestId'
    key RequestId,
    
    @EndUserText.label: 'Email'
    Email,
    
    @EndUserText.label: 'Buisness Partner Number'
    BpNumber,
    
    @EndUserText.label: 'Status'
    Status,
    
    @EndUserText.label: 'Status Text'
    StatusText,
    
    @EndUserText.label: 'Created At'
    CreatedAt
}
