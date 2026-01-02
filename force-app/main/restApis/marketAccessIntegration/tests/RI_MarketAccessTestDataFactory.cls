/**
 * @description Test data factory for Market Access API tests
 * @author Saurav Upreti
 * @date 2025
 */
@IsTest
public class RI_MarketAccessTestDataFactory {
    /**
     * @description Gets the test user from setup
     * @return User The test user
     */
    public static User getTestUser() {
        return [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
    }

    /**
     * @description Generates a dynamic Salesforce file URL for test data
     * @param accountId The account ID to use in the URL (optional, can be null)
     * @return String The dynamically generated file URL
     */
    private static String generateFileUrl(String accountId) {
        String orgDomainUrl = URL.getOrgDomainUrl().toExternalForm();
        
        // Extract the instance from the org domain URL
        // Examples:
        // - https://renegadeinsurancellc--pandora.sandbox.my.salesforce.com -> renegadeinsurancellc--pandora.sandbox
        // - https://renegadeinsurancellc--pandora.sandbox.salesforce.com -> renegadeinsurancellc--pandora.sandbox
        String urlWithoutProtocol = orgDomainUrl.substringAfter('https://');
        String instance = urlWithoutProtocol.substringBefore('.my.salesforce.com');
        if (instance == urlWithoutProtocol) {
            instance = urlWithoutProtocol.substringBefore('.salesforce.com');
        }
        if (String.isBlank(instance)) {
            instance = 'instance';
        }
        
        String fileBaseUrl = 'https://' + instance + '.file.force.com';
        
        String eid = String.isNotBlank(accountId) ? accountId : 'test-account-id';
        
        return fileBaseUrl + '/servlet/rtaImage?eid=' + eid + '&feoid=00NPY000001UjLl&refid=0EMOv000002Dqqr';
    }

    /**
     * @description Creates test data for Market Access API tests
     * Creates carrier, carrier attribute, policy, employee account, and market share
     */
    public static void createTestData() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            Account carrier = RI_TestUtility.createCarrierAccount('Lemonade');
            carrier.Agent_Visibility__c = true;
            
            String fileUrl = generateFileUrl(null);
            carrier.Commission_Percentage__c = '<p><img src="' + fileUrl + '" alt="ezlynx_applicant.png"></img></p><p><br></p><p>10-20%</p>';
            carrier.Carrier_Portal_URL__c = 'https://www.lemonade.com/';
            insert carrier;
            
            Carrier_Attribute__c carrierAttr = RI_TestUtility.createCarrierAttribute(
                carrier.Id,
                null,
                'Homeowners',
                'GA'
            );
            carrierAttr.Rating__c = 'Accepting';
            carrierAttr.Commission_Percent__c = null;
            carrierAttr.Promotions__c = null;
            insert carrierAttr;
            
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;
            
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            policy.VRNA__Policy_Type__c = 'Homeowners';
            policy.VRNA__Department__c = 'Personal';
            insert policy;
            
            Account employeeAccount = new Account(
                Name = 'Test Employee',
                RecordTypeId = RI_TestUtility.EMPLOYEE,
                VRNA__Producers_User_Record__c = UserInfo.getUserId(),
                VRNA__Active_Employee__c = true
            );
            insert employeeAccount;
            
            Policy_Market_Share__c marketShare = RI_TestUtility.createPolicyMarketShare(carrier.Id);
            marketShare.Market_Share__c = 12.5;
            insert marketShare;
        }
    }
}

