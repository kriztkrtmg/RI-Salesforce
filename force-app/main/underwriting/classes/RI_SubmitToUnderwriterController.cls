/**
 * @description Controller for the "Submit To Underwriter" modal.
 * Provides methods to fetch all necessary Policy and related Account data,
 * and to persist the underwriter's inputs back to the Policy record.
 */
public with sharing class RI_SubmitToUnderwriterController {
    /**
     * @description Retrieves a single Policy record along with selected parent Account fields.
     * @param policyId  the Id of the VRNA__Policy__c record to retrieve
     * @return the Policy record (with nested Account data) or null if not found
     * @throws RI_SubmitToUnderwriterException if policyId is null or user lacks read access to Policy
     */
    @AuraEnabled
    public static VRNA__Policy__c getPolicyData(Id policyId) {
        validatePolicyAccess(policyId);
        return fetchPolicyWithAccountData(policyId);
    }

    /**
     * @description Persists only the underwriter's inputs back to the Policy record.
     * @param data              the data to persist
     * @return The ID of the created submission record
     * @throws RI_SubmitToUnderwriterException if policyId is null or user lacks update access to Policy
     */
    @AuraEnabled
    public static Id saveUnderwriterInfo(Map<String, Object> data) {
        try {
            validateUpdateAccess(data);
            Id policyId = (Id) data.get('policyId');
            VRNA__Policy__c policy = fetchPolicyForUpdate(policyId);
            validatePolicyStatus(policy);

            RI_SubmissionService.SubmissionRequest request = new RI_SubmissionService.SubmissionRequest(policy, data);
            return RI_SubmissionService.createSubmission(request);
        } catch (Exception e) {
            throw new RI_SubmitToUnderwriterException(e.getMessage());
        }
    }

    // Helper methods to reduce complexity
    private static void validatePolicyAccess(Id policyId) {
        if (policyId == null) {
            throw new RI_SubmitToUnderwriterException('Policy Id must be provided');
        }
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new RI_SubmitToUnderwriterException('Insufficient access to Policy');
        }
    }

    private static VRNA__Policy__c fetchPolicyWithAccountData(Id policyId) {
        VRNA__Policy__c[] results = [
            SELECT
                Id,
                Name,
                VRNA__First_Named_Insured__c,
                VRNA__Policy_Type__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Issuing_Carrier__r.Name,
                VRNA__Target_Premium__c,
                VRNA__Account__r.VRNA__D_B_A__c,
                VRNA__Account__r.VRNA__Federal_TaxID__c,
                VRNA__Account__r.VRNA__Date_Business_Started__c,
                VRNA__Account__r.Business_NAICS_Code__r.NAICS_Code__c,
                VRNA__Account__r.Business_NAICS_Code__r.NAICS_Description__c,
                VRNA__Account__r.Business_NAICS_Code__r.Industry_Title__c,
                VRNA__Account__r.VRNA__NumberofLocations__c,
                VRNA__Account__r.VRNA__Number_of_Employees__c,
                VRNA__Account__r.AnnualRevenue,
                VRNA__Account__r.VRNA__Estimated_Payroll__c,
                VRNA__Account__r.Experience__c,
                VRNA__Prior_Expired_Policy__c,
                VRNA__Prior_Expired_Policy__r.VRNA__Initial_Premium_Amount__c,
                VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__c,
                VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__r.Name,
                VRNA__Account__r.BillingAddress,
                VRNA__Account__r.ShippingAddress,
                Risk_Address__c,
                Risk_Address__Street__s,
                Risk_Address__City__s,
                Risk_Address__StateCode__s,
                Risk_Address__PostalCode__s,
                Risk_Address__CountryCode__s
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];

        if (results.isEmpty()) {
            return null;
        }

        List<sObject> safe = Security.stripInaccessible(AccessType.READABLE, results).getRecords();
        return (VRNA__Policy__c) safe[0];
    }

    private static void validateUpdateAccess(Map<String, Object> data) {
        if (data == null || data.get('policyId') == null || !Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new RI_SubmitToUnderwriterException('Insufficient access to update Policy');
        }
    }

    private static VRNA__Policy__c fetchPolicyForUpdate(Id policyId) {
        return [
            SELECT Id, VRNA__Target_Premium__c, VRNA__Account__c, VRNA__Status__c, OwnerId
            FROM VRNA__Policy__c
            WHERE Id = :policyId
        ];
    }

    private static void validatePolicyStatus(VRNA__Policy__c policy) {
        if (policy.VRNA__Status__c == 'Submission to Underwriters') {
            throw new RI_SubmitToUnderwriterException('Policy is already submitted to underwriters');
        }
    }

    /**
     * @description Exception class for Submit to Underwriter
     */
    public class RI_SubmitToUnderwriterException extends Exception {
    }
}
