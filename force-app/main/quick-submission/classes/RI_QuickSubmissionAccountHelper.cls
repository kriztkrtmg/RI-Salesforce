/**
 * @description Helper class for account creation and management logic
 * @author Salesforce Developer
 * @date 2025
 */
public with sharing class RI_QuickSubmissionAccountHelper {
    /**
     * @description Creates Account record based on payload data
     * @param payload - CAOSubmissionPayload containing all form data
     * @return Account record with mapped fields
     */
    public static Account createAccount(RI_QuickSubmissionCAOPayload payload) {
        Account acc = setupAccountFromPayload(payload);
        handleAccountInsertOrUpdate(acc);
        RI_QuickSubmissionAccountManagerHelper.assignAccountManagerAndCSR(acc);
        return acc;
    }

    /**
     * @description Sets up account from payload data
     * @param payload - CAOSubmissionPayload containing all form data
     * @return Account record with mapped fields
     */
    private static Account setupAccountFromPayload(RI_QuickSubmissionCAOPayload payload) {
        User user = RI_UserSelector.getUserById(UserInfo.getUserId()).get(0);
        Account acc = RI_SubmissionFieldMapper.mapAccountFields(payload);
        acc.Agency__c = user.VRNA__Agency__c;
        acc.Branch__c = user.VRNA__Branch__c;
        acc.OwnerId = UserInfo.getUserId();
        acc.Creation_Source__c = 'Quick_Submission';
        return acc;
    }

    /**
     * @description Handles account insert or update operations
     * @param account - Account record to insert or update
     */
    private static void handleAccountInsertOrUpdate(Account account) {
        if (Schema.sObjectType.Account.isCreateable() && account.Id == null) {
            insert account;
        } else if (Schema.sObjectType.Account.isUpdateable() && account.Id != null) {
            update account;
        }
    }
}
