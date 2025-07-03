/**
 * Controller for the “Submit To Underwriter” modal.
 * Provides methods to fetch all necessary Policy and related Account data,
 * and to persist the underwriter’s inputs back to the Policy record.
 */
public with sharing class RI_SubmitToUnderwriterController {
    /**
     * Retrieves a single Policy record along with selected parent Account fields.
     * Enforces CRUD/FLS by checking object- and field-level read access,
     * then stripping any inaccessible fields.
     *
     * @param policyId  the Id of the VRNA__Policy__c record to retrieve
     * @return the Policy record (with nested Account data) or null if not found
     * @throws AuraHandledException if policyId is null or user lacks read access
     */
    @AuraEnabled(cacheable=true)
    public static VRNA__Policy__c getPolicyData(Id policyId) {
        if (policyId == null) {
            throw new AuraHandledException('Policy Id must be provided');
        }
        // object-level read check
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('Insufficient access to Policy');
        }

        // fetch policy + related account via custom lookup VRNA__Account__r
        VRNA__Policy__c[] results = [
            SELECT
                Id,
                VRNA__First_Named_Insured__c,
                VRNA__Coverage_Type__c,
                VRNA__Prior_Agency_Carrier__c,
                VRNA__Initial_Premium_Amount__c,
                Underwriter_Submission_Reason__c,
                Coverage_and_Limits__c,
                VRNA__Target_Premium__c,
                /* custom Account lookup */
                VRNA__Account__r.VRNA__D_B_A__c,
                VRNA__Account__r.VRNA__Federal_TaxID__c,
                VRNA__Account__r.VRNA__Date_Business_Started__c,
                VRNA__Account__r.VRNA__NAICS_Code__c,
                VRNA__Account__r.VRNA__NAICS_Code_Description__c,
                VRNA__Account__r.Industry,
                VRNA__Account__r.VRNA__NumberofLocations__c,
                VRNA__Account__r.NumberOfEmployees,
                VRNA__Account__r.AnnualRevenue,
                VRNA__Account__r.VRNA__Estimated_Payroll__c,
                /* compound addresses */
                VRNA__Account__r.BillingAddress,
                VRNA__Account__r.ShippingAddress
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];
        if (results.isEmpty()) {
            return null;
        }

        // strip out non-readable fields
        List<sObject> safe = Security.stripInaccessible(AccessType.READABLE, results).getRecords();
        return (VRNA__Policy__c) safe[0];
    }

    /**
     * Persists only the underwriter’s inputs back to the Policy record.
     * Enforces CRUD/FLS by checking object- and field-level update access,
     * then stripping any inaccessible fields.
     *
     * @param policyId          the Id of the VRNA__Policy__c to update
     * @param submissionReason  the reason provided by the underwriter
     * @param coverageLimits    the coverage and limits requested
     * @param targetPremium     the target premium value
     * @throws AuraHandledException if policyId is null or user lacks update access
     */
    @AuraEnabled
    public static void saveUnderwriterInfo(
        Id      policyId,
        String  submissionReason,
        String  coverageLimits,
        Decimal targetPremium
    ) {
        try{
        if (policyId == null) {
            throw new AuraHandledException('Policy Id must be provided');
        }
        // object & field-level update checks
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()
            || !Schema.sObjectType.VRNA__Policy__c.fields.VRNA__Target_Premium__c.isUpdateable()
            || !Schema.sObjectType.Underwriter_Submission__c.isCreateable()) {
            throw new AuraHandledException('Insufficient access to update Policy');
        }

        VRNA__Policy__c policy = [SELECT Id, VRNA__Target_Premium__c, VRNA__Account__c, VRNA__Status__c FROM VRNA__Policy__c WHERE Id = :policyId];
        if(policy.VRNA__Status__c != 'Submission to Underwriters'){
            policy.VRNA__Target_Premium__c = targetPremium;
            policy.VRNA__Status__c = 'Submission to Underwriters';
            update policy;

        User user = [SELECT Id, Name, Email, Phone FROM User WHERE Id = :UserInfo.getUserId()];
       
        // Create a new Underwriter_Submission__c record
        Underwriter_Submission__c underwriterSubmission = new Underwriter_Submission__c(
            Policy__c = policyId,
            Reason_For_Submitting_to_Underwriter__c = submissionReason,
            Coverage_and_Limits__c = coverageLimits,
            Account__c = policy.VRNA__Account__c,
            Status__c = 'Submitted',
            Submission_Date__c = System.today(),
            Submitted_By__c = user.Id,
            Email__c = user.Email,
            Phone__c = user.Phone,
        );
        insert underwriterSubmission;
        }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}
