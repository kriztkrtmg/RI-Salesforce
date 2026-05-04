/**
 * @description Outbound projection of a Contact for the REST mirror.
 *              Salesforce Ids are never exposed; only Legacy_ContactId__c
 *              and Legacy_AccountId__c round-trip.
 */
@SuppressWarnings('PMD.FieldNamingConventions, PMD.TooManyFields')
public class RI_ContactReadDTO {
    public String legacyContactId;
    public String legacyAccountId;
    public String firstName;
    public String lastName;
    public String email;
    public String phone;
    public String mobilePhone;
    public String dateOfBirth;
    public String gender;
    public String maritalStatus;
    public String occupation;
    public String role;
    public Boolean isPrimary;
    public Consent consent;
    public Datetime createdAt;
    public Datetime updatedAt;

    public class Consent {
        public Boolean allowTexting;
        public Boolean allowEmail;
        public Boolean allowVoice;
    }

    public static RI_ContactReadDTO fromRecord(Contact c) {
        RI_ContactReadDTO dto = new RI_ContactReadDTO();
        dto.legacyContactId = c.Legacy_ContactId__c;
        dto.legacyAccountId = c.Legacy_AccountId__c;
        dto.firstName = c.FirstName;
        dto.lastName = c.LastName;
        dto.email = c.Email;
        dto.phone = c.Phone;
        dto.mobilePhone = c.MobilePhone;
        dto.dateOfBirth = c.Birthdate == null ? null : String.valueOf(c.Birthdate);
        dto.gender = c.RI_Gender__c;
        dto.maritalStatus = c.RI_Marital_Status__c;
        dto.occupation = c.Occupation__c;
        dto.role = c.Contact_Role__c;
        dto.isPrimary = c.Is_Primary__c;
        Consent cn = new Consent();
        cn.allowTexting = c.AllowTexting__c;
        cn.allowEmail = c.Allow_Email__c;
        cn.allowVoice = c.Allow_Voice__c;
        dto.consent = cn;
        dto.createdAt = c.CreatedDate;
        dto.updatedAt = c.LastModifiedDate;
        return dto;
    }

    public static List<RI_ContactReadDTO> fromRecords(List<Contact> contacts) {
        List<RI_ContactReadDTO> out = new List<RI_ContactReadDTO>();
        for (Contact c : contacts) {
            out.add(fromRecord(c));
        }
        return out;
    }
}
