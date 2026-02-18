@SuppressWarnings( 'PMD.MethodNamingConventions' )
@isTest
public class RI_CalloutServicesUtil_TEST {
    
    private static final String SHIPPING_STREET = '1212 Musgrave Street';
    private static final String SHIPPING_CITY = 'Atlanta';
    private static final String SHIPPING_STATE_CODE = 'GA';
    private static final String SHIPPING_POSTAL_CODE = '30305';
    private static final String SHIPPING_COUNTRY_CODE = 'US';
    private static final String MAILING_COUNTY = 'Fulton';
    private static final String LINE_OF_BUSINESS = 'HOME';

    @isTest
    public static void givenAccountWithShippingAddress_WhenBuildAddressNode_ThenReturnAddress(){
        
        Account accountRecord = new Account(
        	Name = 'Account A',
            ShippingStreet = SHIPPING_STREET,
            ShippingCity = SHIPPING_CITY,
            ShippingStateCode = SHIPPING_STATE_CODE,
            ShippingPostalCode = SHIPPING_POSTAL_CODE,
            ShippingCountryCode = SHIPPING_COUNTRY_CODE,
            Mailing_County__c = MAILING_COUNTY
        );
        insert accountRecord;
        
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountRecord.Id, null, false);
        insert policy;
        
        Quote_Request__c quoteRequest = new Quote_Request__c(
        	Policy__c = policy.Id
        );
        insert quoteRequest;
        
        quoteRequest = [SELECT Id, Policy__c, Property__c, Policy__r.VRNA__Account__c FROM Quote_Request__c WHERE Id =: quoteRequest.Id];
        
        Map<String, String> addressNode = RI_CalloutServicesUtil.buildAddressNode(quoteRequest);
        
        System.assertEquals(SHIPPING_STREET, addressNode.get('line1'), 'The street should be correct.');
        System.assertEquals(SHIPPING_CITY, addressNode.get('city'), 'The street should be correct.');
        System.assertEquals(SHIPPING_STATE_CODE, addressNode.get('stateOrProvinceCode'), 'The street should be correct.');
        System.assertEquals(SHIPPING_POSTAL_CODE, addressNode.get('postalCode'), 'The street should be correct.');
        System.assertEquals(MAILING_COUNTY, addressNode.get('county'), 'The street should be correct.');
    }
    
    @isTest
    public static void givenQuoteRequest_WhenGenerateXrefKey_ThenReturnValidXrefId() {
        // Create test Account
        Account accountRecord = new Account(
            Name = 'Test Account Xref',
            ShippingStreet = SHIPPING_STREET,
            ShippingCity = SHIPPING_CITY,
            ShippingStateCode = SHIPPING_STATE_CODE,
            ShippingPostalCode = SHIPPING_POSTAL_CODE,
            ShippingCountryCode = SHIPPING_COUNTRY_CODE,
            Mailing_County__c = MAILING_COUNTY
        );
        insert accountRecord;
        
        // Create test Policy using RI_TestUtility
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountRecord.Id, 'New', false);
        insert policy;
        
        // Create Quote Request with required fields
        Quote_Request__c quoteRequest = new Quote_Request__c(
            Policy__c = policy.Id,
            Line_of_Business_Type__c = LINE_OF_BUSINESS
        );
        insert quoteRequest;
        
        // Query to get the relationship fields populated
        quoteRequest = [
            SELECT Id, Policy__c, Policy__r.VRNA__Account__c, Policy__r.VRNA__Policy_Type__c, 
                   Line_of_Business_Type__c
            FROM Quote_Request__c 
            WHERE Id = :quoteRequest.Id
        ];
        
        Test.startTest();
        String xrefId = RI_CalloutServicesUtil.generateXrefKey(quoteRequest);
        Test.stopTest();
        
        // Verify the xrefId is returned
        System.assertNotEquals(null, xrefId, 'Xref ID should not be null');
        System.assert(String.isNotBlank(xrefId), 'Xref ID should not be blank');
        
        // Verify a record was created in RI_Applicant_Xref_Criteria__c
        List<RI_Applicant_Xref_Criteria__c> xrefRecords = [
            SELECT Id, Account_Id__c, Policy_Ids__c, Policy_Types__c 
            FROM RI_Applicant_Xref_Criteria__c 
            WHERE Id = :xrefId
        ];
        System.assertEquals(1, xrefRecords.size(), 'One xref record should be created');
        System.assertEquals(accountRecord.Id, xrefRecords[0].Account_Id__c, 'Account ID should match');
    }
    
    @isTest
    public static void givenQuoteRequestWithSupersededPolicy_WhenGenerateXrefKey_ThenReturnXrefWithSupersededIds() {
        // Create test Account
        Account accountRecord = new Account(
            Name = 'Test Account Superseded',
            ShippingStreet = SHIPPING_STREET,
            ShippingCity = SHIPPING_CITY,
            ShippingStateCode = SHIPPING_STATE_CODE,
            ShippingPostalCode = SHIPPING_POSTAL_CODE,
            ShippingCountryCode = SHIPPING_COUNTRY_CODE,
            Mailing_County__c = MAILING_COUNTY
        );
        insert accountRecord;
        
        // Create the new policy (superseding)
        VRNA__Policy__c newPolicy = RI_TestUtility.createPolicy(accountRecord.Id, 'New', false);
        insert newPolicy;
        
        // Create old policy that is superseded by the new policy
        VRNA__Policy__c oldPolicy = RI_TestUtility.createPolicy(accountRecord.Id, 'Expired', false);
        oldPolicy.VRNA__Superseded_By__c = newPolicy.Id;
        insert oldPolicy;
        
        // Create Quote Request for the new policy
        Quote_Request__c quoteRequest = new Quote_Request__c(
            Policy__c = newPolicy.Id,
            Line_of_Business_Type__c = LINE_OF_BUSINESS
        );
        insert quoteRequest;
        
        // Query to get the relationship fields populated
        quoteRequest = [
            SELECT Id, Policy__c, Policy__r.VRNA__Account__c, Policy__r.VRNA__Policy_Type__c, 
                   Line_of_Business_Type__c
            FROM Quote_Request__c 
            WHERE Id = :quoteRequest.Id
        ];
        
        Test.startTest();
        String xrefId = RI_CalloutServicesUtil.generateXrefKey(quoteRequest);
        Test.stopTest();
        
        // Verify the xrefId is returned
        System.assertNotEquals(null, xrefId, 'Xref ID should not be null');
        
        // Verify the xref record includes superseded policy
        List<RI_Applicant_Xref_Criteria__c> xrefRecords = [
            SELECT Id, Account_Id__c, Policy_Ids__c, Policy_Types__c, Superseded_Policy_Ids__c 
            FROM RI_Applicant_Xref_Criteria__c 
            WHERE Id = :xrefId
        ];
        System.assertEquals(1, xrefRecords.size(), 'One xref record should be created');
        System.assert(
            xrefRecords[0].Superseded_Policy_Ids__c != null && 
            xrefRecords[0].Superseded_Policy_Ids__c.contains(oldPolicy.Id),
            'Superseded policy ID should be included'
        );
    }
    
    @isTest
    public static void givenExistingXref_WhenGenerateXrefKeyWithSameAccount_ThenReturnExistingXref() {
        // Create test Account
        Account accountRecord = new Account(
            Name = 'Test Account Existing Xref',
            ShippingStreet = SHIPPING_STREET,
            ShippingCity = SHIPPING_CITY,
            ShippingStateCode = SHIPPING_STATE_CODE,
            ShippingPostalCode = SHIPPING_POSTAL_CODE,
            ShippingCountryCode = SHIPPING_COUNTRY_CODE,
            Mailing_County__c = MAILING_COUNTY
        );
        insert accountRecord;
        
        // Create first policy
        VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(accountRecord.Id, 'New', false);
        insert policy1;
        
        // Create first Quote Request
        Quote_Request__c quoteRequest1 = new Quote_Request__c(
            Policy__c = policy1.Id,
            Line_of_Business_Type__c = LINE_OF_BUSINESS
        );
        insert quoteRequest1;
        
        quoteRequest1 = [
            SELECT Id, Policy__c, Policy__r.VRNA__Account__c, Policy__r.VRNA__Policy_Type__c, 
                   Line_of_Business_Type__c
            FROM Quote_Request__c 
            WHERE Id = :quoteRequest1.Id
        ];
        
        // Generate first xref
        String xrefId1 = RI_CalloutServicesUtil.generateXrefKey(quoteRequest1);
        
        // Create second policy for same account
        VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(accountRecord.Id, 'New', false);
        insert policy2;
        
        // Create second Quote Request
        Quote_Request__c quoteRequest2 = new Quote_Request__c(
            Policy__c = policy2.Id,
            Line_of_Business_Type__c = LINE_OF_BUSINESS
        );
        insert quoteRequest2;
        
        quoteRequest2 = [
            SELECT Id, Policy__c, Policy__r.VRNA__Account__c, Policy__r.VRNA__Policy_Type__c, 
                   Line_of_Business_Type__c
            FROM Quote_Request__c 
            WHERE Id = :quoteRequest2.Id
        ];
        
        Test.startTest();
        String xrefId2 = RI_CalloutServicesUtil.generateXrefKey(quoteRequest2);
        Test.stopTest();
        
        // Both calls should return the same xref ID (upsert behavior)
        System.assertEquals(xrefId1, xrefId2, 'Same xref ID should be returned for same account and LOB');
    }
}