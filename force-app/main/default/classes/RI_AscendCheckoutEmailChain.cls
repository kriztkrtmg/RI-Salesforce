/**
 * @description Invocable Apex class to send Ascend Checkout emails.
 *              Sends emails for Initiated, Completed, and Payment Successful events.
 *              Uses 'without sharing' because this is a system-level notification
 *              chain invoked by record-triggered flows. The billing record query
 *              must succeed regardless of the running user's sharing access.
 * @author Sumee
 * @date 2026-01-21
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_AscendCheckoutEmailChain {
    private static final String EMAIL_TYPE_INITIATED = 'Initiated';
    private static final String EMAIL_TYPE_COMPLETED = 'Completed';
    private static final String EMAIL_TYPE_PAYMENT_SUCCESSFUL = 'PaymentSuccessful';

    /**
     * @description Test-visible flag to bypass email sending during tests.
     *              Set to true in test classes that create Ascend_Billable__c records
     *              but don't need to test the email sending functionality.
     */
    @TestVisible
    private static Boolean bypassEmailSending = false;

    /**
     * @description Main invocable method called from Flow
     * @param requests List of email requests
     */
    @InvocableMethod(label='Send Ascend Checkout Email')
    public static void sendEmailChain(List<RI_AscendCheckoutEmailRequest> requests) {
        if (bypassEmailSending || requests == null || requests.isEmpty()) {
            return;
        }

        Map<Id, RI_AscendCheckoutEmailRequest> requestMap = buildRequestMap(requests);
        if (requestMap.isEmpty()) {
            return;
        }

        Map<Id, AcctSeed__Billing__c> billingMap = queryBillingRecords(requestMap.keySet());
        processEmailRequests(requestMap, billingMap);
    }

    /**
     * @description Builds a map of valid billing IDs to requests
     * @param requests List of email requests
     * @return Map of billing ID to request
     */
    private static Map<Id, RI_AscendCheckoutEmailRequest> buildRequestMap(
        List<RI_AscendCheckoutEmailRequest> requests
    ) {
        Map<Id, RI_AscendCheckoutEmailRequest> requestMap = new Map<Id, RI_AscendCheckoutEmailRequest>();
        for (RI_AscendCheckoutEmailRequest req : requests) {
            if (req.billingId != null && String.isNotBlank(req.emailType)) {
                requestMap.put(req.billingId, req);
            }
        }
        return requestMap;
    }

    /**
     * @description Queries billing records in batch
     * @param billingIds Set of billing record IDs
     * @return Map of billing ID to billing record
     */
    private static Map<Id, AcctSeed__Billing__c> queryBillingRecords(Set<Id> billingIds) {
        return new Map<Id, AcctSeed__Billing__c>(
            [
                SELECT Id, VRAS__Policy__c
                FROM AcctSeed__Billing__c
                WHERE Id IN :billingIds
            ]
        );
    }

    /**
     * @description Processes email requests
     * @param requestMap Map of billing ID to request
     * @param billingMap Map of billing ID to billing record
     */
    private static void processEmailRequests(
        Map<Id, RI_AscendCheckoutEmailRequest> requestMap,
        Map<Id, AcctSeed__Billing__c> billingMap
    ) {
        for (Id billingId : requestMap.keySet()) {
            RI_AscendCheckoutEmailRequest req = requestMap.get(billingId);
            AcctSeed__Billing__c billing = billingMap.get(billingId);
            if (billing == null) {
                continue;
            }

            try {
                Id finalPolicyId = req.policyId != null ? req.policyId : billing.VRAS__Policy__c;
                sendEmailByType(req.emailType, billing, finalPolicyId);
            } catch (Exception e) {
                handleException(e);
            }
        }
    }

    /**
     * @description Routes to appropriate email sending method
     * @param emailType Type of email to send
     * @param billing Billing record
     * @param policyId Policy record ID
     */
    private static void sendEmailByType(String emailType, AcctSeed__Billing__c billing, Id policyId) {
        if (emailType == EMAIL_TYPE_INITIATED) {
            RI_AscendCheckoutEmailService.sendInitiatedEmail(billing, policyId);
        } else if (emailType == EMAIL_TYPE_COMPLETED) {
            RI_AscendCheckoutEmailService.sendCompletedEmail(billing, policyId);
        } else if (emailType == EMAIL_TYPE_PAYMENT_SUCCESSFUL) {
            RI_AscendCheckoutEmailService.sendPaymentSuccessfulEmail(billing, policyId);
        }
    }

    /**
     * @description Handles exceptions during email processing.
     *              Logs errors but does not re-throw to avoid breaking
     *              flows that call this invocable action.
     * @param e Exception to handle
     */
    private static void handleException(Exception e) {
        Logger.error(e.getMessage(), e);
        Logger.saveLog();
    }
}
