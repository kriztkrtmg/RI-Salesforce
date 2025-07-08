/**
 * @description Controller for the “Submit To Underwriter” modal.
 * Provides methods to fetch all necessary Policy and related Account data,
 * and to persist the underwriter’s inputs back to the Policy record.
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_SubmitToUnderwriterController {
    /**
     * @description Retrieves a single Policy record along with selected parent Account fields.
     * @param policyId  the Id of the VRNA__Policy__c record to retrieve
     * @return the Policy record (with nested Account data) or null if not found
     * @throws AuraHandledException if policyId is null or user lacks read access to Policy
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
                Name,
                VRNA__First_Named_Insured__c,
                VRNA__Policy_Type__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Issuing_Carrier__r.Name,
                VRNA__Target_Premium__c,
                /* custom Account lookup */
                VRNA__Account__r.VRNA__D_B_A__c,
                VRNA__Account__r.VRNA__Federal_TaxID__c,
                VRNA__Account__r.VRNA__Date_Business_Started__c,
                VRNA__Account__r.Business_NAICS_Code__r.NAICS_Code__c,
                VRNA__Account__r.Business_NAICS_Code__r.NAICS_Description__c,
                VRNA__Account__r.Business_NAICS_Code__r.Industry_Title__c,
                VRNA__Account__r.VRNA__NumberofLocations__c,
                VRNA__Account__r.NumberOfEmployees,
                VRNA__Account__r.AnnualRevenue,
                VRNA__Account__r.VRNA__Estimated_Payroll__c,
                VRNA__Account__r.Years_of_Experience__c,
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
     * @description Persists only the underwriter’s inputs back to the Policy record.
     * @param policyId          the Id of the VRNA__Policy__c to update
     * @param submissionReason  the reason provided by the underwriter
     * @param coverageLimits    the coverage and limits requested
     * @param targetPremium     the target premium value
     * @throws AuraHandledException if policyId is null or user lacks update access to Policy
     */
    @AuraEnabled
    public static void saveUnderwriterInfo(
        Id policyId,
        String submissionReason,
        String coverageLimits,
        Decimal targetPremium
    ) {
        try {
            // object & field-level update checks
            if (
                policyId == null ||
                !Schema.sObjectType.VRNA__Policy__c.isUpdateable() ||
                !Schema.sObjectType.Underwriting_Submission__c.isCreateable() ||
                !Schema.sObjectType.Underwriting_Submission__c.isAccessible() ||
                !Schema.sObjectType.User.isAccessible()
            ) {
                throw new AuraHandledException('Insufficient access to update Policy');
            }

            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Target_Premium__c, VRNA__Account__c, VRNA__Status__c, OwnerId
                FROM VRNA__Policy__c
                WHERE Id = :policyId
            ];
            createUnderwritingSubmission(policy, submissionReason, coverageLimits, targetPremium);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * @description Creates a new Underwriting_Submission__c record.
     * @param policy          the Policy record to update
     * @param submissionReason  the reason provided by the underwriter
     * @param coverageLimits    the coverage and limits requested
     * @param targetPremium     the target premium value
     */
    public static void createUnderwritingSubmission(
        VRNA__Policy__c policy,
        String submissionReason,
        String coverageLimits,
        Decimal targetPremium
    ) {
        if (policy.VRNA__Status__c == 'Submission to Underwriters') {
            throw new AuraHandledException('Policy is already submitted to underwriters');
        }

        if (
            Schema.sObjectType.VRNA__Policy__c.fields.VRNA__Target_Premium__c.isUpdateable() &&
            Schema.sObjectType.VRNA__Policy__c.fields.VRNA__Status__c.isUpdateable() &&
            Schema.sObjectType.Underwriting_Submission__c.isCreateable() &&
            Schema.sObjectType.Group.isAccessible()
        ) {
            User user = [SELECT Id, Name, Email, Phone FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];

            ID queueId = [
                SELECT Id
                FROM Group
                WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
                LIMIT 1
            ]
            .Id;

            // Create a new Underwriting_Submission__c record
            Underwriting_Submission__c underwriterSubmission = new Underwriting_Submission__c(
                Policy__c = policy.Id,
                Reason_For_Submitting_to_Underwriter__c = submissionReason,
                Coverage_and_Limits_Details__c = coverageLimits,
                Account__c = policy.VRNA__Account__c,
                Status__c = 'Submitted',
                Submitted_Date__c = System.today(),
                Submitted_By__c = user.Id,
                Email__c = user.Email,
                Phone__c = user.Phone,
                OwnerId = queueId
            );
            insert underwriterSubmission;

            policy.VRNA__Target_Premium__c = targetPremium;
            policy.VRNA__Status__c = 'Submission to Underwriters';
            update policy;
        } else {
            throw new AuraHandledException('Insufficient access to create Underwriting Submission');
        }
    }
}
