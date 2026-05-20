/**
 * @description Outbound projection of a Sub-Producer membership for the REST mirror.
 *              Each row represents one Agency_Member__c — a (User, Agency) pair
 *              whose employee Account is flagged as Sub-Producer.
 *              Salesforce Ids (User, Agency, Account) are never exposed.
 */
@SuppressWarnings('PMD.FieldNamingConventions')
public class RI_SubProducerReadDTO {
    public String username;
    public String firstName;
    public String lastName;
    public String fullName;
    public String email;
    public String phone;
    public String mobilePhone;
    public String title;
    public Boolean userIsActive;
    public String externalAgencyId;
    public String agencyName;
    public String agencyStatus;
    public String role;
    public String primaryProducerUsername;
    public String activeStatus;
    public Date onboardingDate;
    public Date offboardingDate;
    public Datetime createdAt;
    public Datetime updatedAt;

    public static RI_SubProducerReadDTO fromRecord(Agency_Member__c m) {
        RI_SubProducerReadDTO dto = new RI_SubProducerReadDTO();
        if (m.User__r != null) {
            dto.username = m.User__r.Username;
            dto.firstName = m.User__r.FirstName;
            dto.lastName = m.User__r.LastName;
            dto.fullName = m.User__r.Name;
            dto.email = m.User__r.Email;
            dto.phone = m.User__r.Phone;
            dto.mobilePhone = m.User__r.MobilePhone;
            dto.title = m.User__r.Title;
            dto.userIsActive = m.User__r.IsActive;
        }
        if (m.Agency__r != null) {
            dto.externalAgencyId = m.Agency__r.External_Agency_Id__c;
            dto.agencyName = m.Agency__r.Name;
            dto.agencyStatus = m.Agency__r.Agency_Status__c;
        }
        dto.role = m.Agency_Member_Role__c;
        dto.primaryProducerUsername = m.Primary_Producer__r == null ? null : m.Primary_Producer__r.Username;
        dto.activeStatus = m.Active_Status__c;
        dto.onboardingDate = m.Onboarding_Date__c;
        dto.offboardingDate = m.Offboarding_Date__c;
        dto.createdAt = m.CreatedDate;
        dto.updatedAt = m.LastModifiedDate;
        return dto;
    }

    public static List<RI_SubProducerReadDTO> fromRecords(List<Agency_Member__c> members) {
        List<RI_SubProducerReadDTO> out = new List<RI_SubProducerReadDTO>();
        for (Agency_Member__c m : members) {
            out.add(fromRecord(m));
        }
        return out;
    }
}
