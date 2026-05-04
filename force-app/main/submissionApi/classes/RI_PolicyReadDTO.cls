/**
 * @description Outbound projection of VRNA__Policy__c for the REST mirror.
 *              Salesforce Ids are never exposed; only Legacy_PolicyId__c
 *              and Legacy_AccountId__c round-trip.
 */
@SuppressWarnings('PMD.FieldNamingConventions, PMD.TooManyFields')
public class RI_PolicyReadDTO {
    public String legacyPolicyId;
    public String legacyAccountId;
    public String policyNumber;
    public String status;
    public String policyType;
    public String department;
    public String effectiveDate;
    public String expirationDate;
    public String boundDate;
    public Decimal annualPremium;
    public String billingFrequency;
    public String billingType;
    public String submissionId;
    public String creationSource;
    public Datetime createdAt;
    public Datetime updatedAt;

    public static RI_PolicyReadDTO fromRecord(VRNA__Policy__c p) {
        RI_PolicyReadDTO dto = new RI_PolicyReadDTO();
        dto.legacyPolicyId = p.Legacy_PolicyId__c;
        dto.legacyAccountId = p.Legacy_AccountId__c;
        dto.policyNumber = p.VRNA__Policy_Number__c;
        dto.status = p.VRNA__Status__c;
        dto.policyType = p.VRNA__Policy_Type__c;
        dto.department = p.VRNA__Department__c;
        dto.effectiveDate = p.VRNA__Effective_Date__c == null ? null : String.valueOf(p.VRNA__Effective_Date__c);
        dto.expirationDate = p.VRNA__Expiration_Date__c == null ? null : String.valueOf(p.VRNA__Expiration_Date__c);
        dto.boundDate = p.VRNA__Date_First_Written__c == null ? null : String.valueOf(p.VRNA__Date_First_Written__c);
        dto.annualPremium = p.VRNA__Initial_Premium_Amount__c;
        dto.billingFrequency = p.VRNA__Billing_Frequency__c;
        dto.billingType = p.VRNA__Billing_Type__c;
        dto.submissionId = p.Submission_Id__c;
        dto.creationSource = p.Creation_Source__c;
        dto.createdAt = p.CreatedDate;
        dto.updatedAt = p.LastModifiedDate;
        return dto;
    }

    public static List<RI_PolicyReadDTO> fromRecords(List<VRNA__Policy__c> policies) {
        List<RI_PolicyReadDTO> out = new List<RI_PolicyReadDTO>();
        for (VRNA__Policy__c p : policies) {
            out.add(fromRecord(p));
        }
        return out;
    }
}
