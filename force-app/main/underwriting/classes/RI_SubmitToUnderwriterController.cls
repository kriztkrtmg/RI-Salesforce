/**
 * @description Controller for the “Submit To Underwriter” modal.
 * Provides methods to fetch all necessary Policy and related Account data,
 * and to persist the underwriter’s inputs back to the Policy record.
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
        if (policyId == null) {
            throw new RI_SubmitToUnderwriterException('Policy Id must be provided');
        }
        // object-level read check
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new RI_SubmitToUnderwriterException('Insufficient access to Policy');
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
                VRNA__Account__r.VRNA__Number_of_Employees__c,
                VRNA__Account__r.AnnualRevenue,
                VRNA__Account__r.VRNA__Estimated_Payroll__c,
                VRNA__Account__r.Experience__c,
                VRNA__Prior_Expired_Policy__c,
                VRNA__Prior_Expired_Policy__r.VRNA__Initial_Premium_Amount__c,
                VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__c,
                VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__r.Name,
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
     * @param data              the data to persist
     * @throws RI_SubmitToUnderwriterException if policyId is null or user lacks update access to Policy
     */
    @AuraEnabled
    public static void saveUnderwriterInfo(Map<String, Object> data) {
        try {
            // object & field-level update checks
            if (data == null || data.get('policyId') == null || !Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                throw new RI_SubmitToUnderwriterException('Insufficient access to update Policy');
            }

            Id policyId = (Id) data.get('policyId');
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Target_Premium__c, VRNA__Account__c, VRNA__Status__c, OwnerId
                FROM VRNA__Policy__c
                WHERE Id = :policyId
            ];
            if (policy.VRNA__Status__c == 'Submission to Underwriters') {
                throw new RI_SubmitToUnderwriterException('Policy is already submitted to underwriters');
            }
            createUnderwritingSubmission(policy, data);
        } catch (Exception e) {
            throw new RI_SubmitToUnderwriterException(e.getMessage());
        }
    }

    /**
     * @description Creates a new Underwriting_Submission__c record.
     * @param policy          the Policy record to update
     * @param data              the data to persist
     */
    public static void createUnderwritingSubmission(VRNA__Policy__c policy, Map<String, Object> data) {
        String submissionReason = (String) data.get('submissionReason');
        String coverageLimits = (String) data.get('coverageLimits');
        Decimal targetPremium = (Decimal) data.get('targetPremium');

        if (
            Schema.sObjectType.Underwriting_Submission__c.isCreateable() &&
            Schema.sObjectType.Group.isAccessible() &&
            Schema.sObjectType.Account.isUpdateable() &&
            Schema.sObjectType.User.isAccessible() &&
            Schema.sObjectType.VRNA__Policy__c.isUpdateable()
        ) {
            try {
                User user = [SELECT Id, Name, Email, Phone FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];

                ID queueId = [
                    SELECT Id
                    FROM Group
                    WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
                    LIMIT 1
                ]
                .Id;
                updateAccount(data, policy.VRNA__Account__c);

                policy.VRNA__Target_Premium__c = targetPremium;
                policy.VRNA__Status__c = 'Submission to Underwriters';
                update policy;
                // Create a new Underwriting_Submission__c record
                Underwriting_Submission__c underwriterSubmission = new Underwriting_Submission__c(
                    Policy__c = policy.Id,
                    Reason_for_Submitting_to_Underwriter__c = submissionReason,
                    Coverage_and_Limits_Details__c = coverageLimits,
                    Account__c = policy.VRNA__Account__c,
                    Status__c = 'Unclaimed',
                    Submitted_By__c = user.Id,
                    Email__c = user.Email,
                    Phone__c = user.Phone,
                    OwnerId = queueId
                );
                insert underwriterSubmission;
            } catch (Exception e) {
                throw new RI_SubmitToUnderwriterException(e.getMessage());
            }
        } else {
            throw new RI_SubmitToUnderwriterException('Insufficient access to create Underwriting Submission');
        }
    }

    /**
     * @description Updates the Account record with the underwriter's inputs.
     * @param data              the data to persist
     * @param accountId         the Id of the Account record to update
     */
    public static void updateAccount(Map<String, Object> data, Id accountId) {
        Decimal numberOfEmployees = parseDecimal(data.get('numberOfEmployees'));
        Decimal annualRevenue = parseDecimal(data.get('annualRevenue'));
        Decimal estimatedPayroll = parseDecimal(data.get('estimatedPayroll'));
        String yearsOfExperience = (String) data.get('yearsOfExperience');
        Decimal numberOfLocations = parseDecimal(data.get('numberOfLocations'));
        String dba = (String) data.get('dba');
        Date dateBusinessStarted = parseDateBusinessStarted(data.get('dateBusinessStarted'));
        String federalTaxID = (String) data.get('federalTaxID');

        if (Schema.sObjectType.Account.isUpdateable()) {
            TF_TriggerHandlerBase.bypass('TF_AccountTriggerHandler');
            try {
                Account account = new Account(
                    Id = accountId,
                    VRNA__Number_of_Employees__c = numberOfEmployees == null ? null : numberOfEmployees.intValue(),
                    AnnualRevenue = annualRevenue,
                    VRNA__Estimated_Payroll__c = estimatedPayroll,
                    Experience__c = yearsOfExperience,
                    VRNA__D_B_A__c = dba,
                    VRNA__Federal_TaxID__c = federalTaxID,
                    VRNA__NumberofLocations__c = numberOfLocations == null ? null : numberOfLocations.intValue(),
                    VRNA__Date_Business_Started__c = dateBusinessStarted
                );

                update account;
            } catch (Exception e) {
                throw new RI_SubmitToUnderwriterException(e.getMessage());
            } finally {
                TF_TriggerHandlerBase.clearBypass('TF_AccountTriggerHandler');
            }
        } else {
            throw new RI_SubmitToUnderwriterException('Insufficient access to update Account');
        }
    }

    /**
     * @description Parses the date business started from the data object.
     * @param dateBusinessStartedObj the date object to parse
     * @return the parsed Date or null if parsing fails
     */
    private static Date parseDateBusinessStarted(Object dateBusinessStartedObj) {
        if (dateBusinessStartedObj == null || dateBusinessStartedObj == '') {
            return null;
        }

        if (dateBusinessStartedObj instanceof Date) {
            return (Date) dateBusinessStartedObj;
        }

        if (dateBusinessStartedObj instanceof String) {
            String dateStr = (String) dateBusinessStartedObj;
            if (dateStr != null && dateStr.trim() != '') {
                try {
                    return Date.valueOf(dateStr);
                } catch (Exception e) {
                    // If date parsing fails, return null
                    return null;
                }
            }
        }

        return null;
    }

    /**
     * @description Parses a value to Decimal, handling both String and numeric inputs.
     * @param value the value to parse
     * @return the parsed Decimal or null if parsing fails
     */
    private static Decimal parseDecimal(Object value) {
        if (value == null) {
            return null;
        }

        if (value instanceof Decimal) {
            return (Decimal) value;
        }

        if (value instanceof Integer) {
            return (Decimal) value;
        }

        if (value instanceof String) {
            String strValue = (String) value;
            if (strValue.trim() == '') {
                return null;
            }
            try {
                return Decimal.valueOf(strValue);
            } catch (Exception e) {
                return null;
            }
        }

        return null;
    }

    /**
     * @description Exception class for Submit to Underwriter
     */
    public class RI_SubmitToUnderwriterException extends Exception {
    }
}
