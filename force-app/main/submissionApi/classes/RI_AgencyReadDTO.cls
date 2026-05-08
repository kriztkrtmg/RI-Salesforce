/**
 * @description Outbound projection of Agency__c for the REST mirror.
 *              Includes the Unique_Agency_ID__c formula (read-only) for
 *              compatibility with existing reporting consumers, alongside
 *              the new External_Agency_Id__c which is the write-side key.
 *              Salesforce Ids are not exposed.
 *
 *              Agency_Owner_Email__c (formula) and Agency_Owner_Name__c (Account
 *              lookup) are intentionally not surfaced — exposing the Account Id
 *              violates the no-SF-Id rule. A future sub-resource can resolve the
 *              owner by external key if consumers need it.
 */
@SuppressWarnings('PMD.FieldNamingConventions, PMD.TooManyFields')
public class RI_AgencyReadDTO {
    public String externalAgencyId;
    public String uniqueAgencyId;
    public String name;
    public String dbaName;
    public String agencyStatus;
    public String agencyType;
    public String currentStatus;
    public String tier;
    public String typeOfOffice;
    public String franchisePlan;
    public String agencySequence;
    public Boolean financed;
    public Decimal pendingPayment;
    public Date onboardingDate;
    public Date contractSigningDate;
    public String agencyLandingPage;
    public String facebookPage;
    public String otherExternalPage;
    public String gmbProfile;
    public String gmbRating;
    public String teamPhoto;
    public String bizDevLink;
    public Datetime createdAt;
    public Datetime updatedAt;

    public static RI_AgencyReadDTO fromRecord(Agency__c a) {
        RI_AgencyReadDTO dto = new RI_AgencyReadDTO();
        dto.externalAgencyId = a.External_Agency_Id__c;
        dto.uniqueAgencyId = a.Unique_Agency_ID__c;
        dto.name = a.Name;
        dto.dbaName = a.DBA_Name__c;
        dto.agencyStatus = a.Agency_Status__c;
        dto.agencyType = a.Agency_Type__c;
        dto.currentStatus = a.Current_Status__c;
        dto.tier = a.Tier__c;
        dto.typeOfOffice = a.Type_Of_Office__c;
        dto.franchisePlan = a.Franchise_Plan__c;
        dto.agencySequence = a.Agency_Sequence__c;
        dto.financed = a.Financed__c;
        dto.pendingPayment = a.Pending_Payment__c;
        dto.onboardingDate = a.Onboarding_Date__c;
        dto.contractSigningDate = a.Contract_Signing_Date__c;
        dto.agencyLandingPage = a.Agency_Landing_Page__c;
        dto.facebookPage = a.Facebook_Page__c;
        dto.otherExternalPage = a.Other_External_Page__c;
        dto.gmbProfile = a.GMB_Profile__c;
        dto.gmbRating = a.GMB_Rating__c;
        dto.teamPhoto = a.Team_Photo__c;
        dto.bizDevLink = a.Biz_Dev_Link__c;
        dto.createdAt = a.CreatedDate;
        dto.updatedAt = a.LastModifiedDate;
        return dto;
    }

    public static List<RI_AgencyReadDTO> fromRecords(List<Agency__c> agencies) {
        List<RI_AgencyReadDTO> out = new List<RI_AgencyReadDTO>();
        for (Agency__c a : agencies) {
            out.add(fromRecord(a));
        }
        return out;
    }
}
