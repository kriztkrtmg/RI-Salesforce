/**
 * @description Test class for RI_CompanySearchTransformer
 * @date 2025
 */
@IsTest
private class RI_CompanySearchTransformer_TEST {
    
    /**
     * @description Setup test data
     */
    @TestSetup
    static void setupTestData() {
        Account carrier = RI_TestUtility.createCarrierAccount('Lemonade Insurance');
        carrier.Carrier_Short_Name__c = 'Lemonade';
        insert carrier;
        
        Carrier_Attribute__c attr1 = new Carrier_Attribute__c(
            Carrier__c = carrier.Id,
            Appointed_LOBs__c = 'Homeowners',
            Sub_LOBs__c = 'HO3',
            State__c = 'OH',
            Rater_Available__c = true,
            Commission_Percent__c = '13.5',
            Discounts__c = 'Automatic Payments Discount;Claim Free Discount'
        );
        insert attr1;
    }
    
    /**
     * @description Test transforming single carrier attribute record
     */
    @IsTest
    static void testTransformRecords_SingleRecord() {
        List<Carrier_Attribute__c> records = [
            SELECT Id, Carrier__c, Carrier__r.Name, Carrier__r.Carrier_Short_Name__c,
                   Carrier__r.Carrier_Portal_URL__c, Carrier__r.Mailing_Address__c,
                   Carrier__r.VRNA__NAIC__c, Carrier__r.NAIC_Group_Code__c,
                   Carrier__r.VRNA__MGA_Broker_Checkbox__c, Carrier__r.Internal_Contact_Detail__c,
                   Appointed_LOBs__c, Sub_LOBs__c, State__c, Accepting_Appointments__c,
                   Additional_Qualifier__c, Additional_Qualifier_c__c, Rater_Available__c,
                   Appointment_Fees__c, Commission_Percent__c, Discounts__c, Promotions__c
            FROM Carrier_Attribute__c
            LIMIT 1
        ];
        
        Test.startTest();
        List<RI_CompanySearchDTOs.CompanySearchResponse> companies = 
            RI_CompanySearchTransformer.transformRecords(records);
        Test.stopTest();
        
        System.assertNotEquals(null, companies, 'Companies list should not be null');
        System.assertEquals(1, companies.size(), 'Should return one company');
        
        RI_CompanySearchDTOs.CompanySearchResponse company = companies[0];
        
        // Verify company basic fields
        System.assertEquals('Lemonade Insurance', company.companyName, 'Company name should match');
        System.assertEquals('Lemonade', company.companyShortName, 'Short name should match');
        
        // Verify carrier attributes
        System.assertNotEquals(null, company.carrierAttributes, 'Carrier attributes should not be null');
        System.assertEquals(1, company.carrierAttributes.size(), 'Should have one carrier attribute');
        
        RI_CompanySearchDTOs.CarrierAttribute attr = company.carrierAttributes[0];
        System.assertEquals('Homeowners', attr.lobType, 'LOB type should match');
        System.assertEquals(1, attr.availableStates.size(), 'Should have one state');
        System.assertEquals('OH', attr.availableStates[0], 'State should be OH');
    }
    
    /**
     * @description Test transforming empty list
     */
    @IsTest
    static void testTransformRecords_EmptyList() {
        Test.startTest();
        List<RI_CompanySearchDTOs.CompanySearchResponse> companies = 
            RI_CompanySearchTransformer.transformRecords(new List<Carrier_Attribute__c>());
        Test.stopTest();
        
        System.assertNotEquals(null, companies, 'Companies list should not be null');
        System.assertEquals(0, companies.size(), 'Empty input should return empty list');
    }
}
