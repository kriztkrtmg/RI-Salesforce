/**
 * @description Inbound payload for Agency POST/PATCH on the REST mirror.
 *              All fields optional on PATCH; on POST, name/externalAgencyId/agencyStatus/agencyType
 *              are required.
 *
 *              Excluded by design:
 *              - Mailing_Address__c, Office_Location__c, Billing_Address__c — compound Address
 *                fields are not writable through this DTO; surfaced read-only on RI_AgencyReadDTO.
 *              - Agency_Owner_Email__c — formula off Agency_Owner_Name__r, not writable.
 *              - Agency_Owner_Name__c — Lookup to Account; would require a separate sub-resource
 *                to safely resolve a User/Account by external key.
 */
@SuppressWarnings('PMD.FieldNamingConventions')
public class RI_AgencyDTO {
    public String externalAgencyId;
    public String name;
    public String dbaName;
    public String agencyStatus;
    public String agencyType;
    public String tier;
    public String typeOfOffice;
    public String franchisePlan;
    public Boolean financed;
    public Decimal pendingPayment;
    public String onboardingDate;
    public String contractSigningDate;
    public String agencyLandingPage;
    public String facebookPage;
    public String otherExternalPage;
    public String gmbProfile;
    public String gmbRating;
    public String teamPhoto;
    public String bizDevLink;
}
