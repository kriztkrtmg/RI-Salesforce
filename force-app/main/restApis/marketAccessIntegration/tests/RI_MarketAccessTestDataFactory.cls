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
     * @description Creates test data for Market Access API tests
     * Creates carrier, carrier attribute, policy, employee account, and market share
     */
    public static void createTestData() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            Account carrier = RI_TestUtility.createCarrierAccount('Lemonade');
            carrier.Agent_Visibility__c = true;
            carrier.Commission_Percentage__c = '<p><img src="https://renegadeinsurancellc--pandora.sandbox.file.force.com/servlet/rtaImage?eid=001Ov000011vrL5&amp;feoid=00NPY000001UjLl&amp;refid=0EMOv000002Dqqr" alt="ezlynx_applicant.png"></img></p><p><br></p><p>10-20%</p>';
            carrier.Carrier_Portal_URL__c = 'https://www.lemonade.com/';
            insert carrier;
            
            Carrier_Attribute__c carrierAttr = new Carrier_Attribute__c(
                Carrier__c = carrier.Id,
                Additional_Qualifier_c__c = 'Personal',
                Appointed_LOBs__c = 'Homeowners',
                State__c = 'GA',
                Rating__c = 'Accepting',
                Rater_Available__c = true,
                Commission_Percent__c = null,
                Promotions__c = null
            );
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

