@IsTest
private class RI_RNQ_QueryHelper_TEST {
    @TestSetup
    static void setupData() {
        Account acct = RI_TestUtility.createAccount('Test Account1');
        acct.ShippingStreet = 'Street1';
        acct.ShippingPostalCode = '10101';
        acct.ShippingStateCode = 'GA';

        Account carrierAcct = RI_TestUtility.createCarrierAccount('Test CarrierAccount1');
        Account employeeAcct = RI_TestUtility.createEmployeeAccount('Employee Account', UserInfo.getUserId());
        List<Account> accountsToInsert = new List<Account>{ acct, carrierAcct, employeeAcct };
        insert accountsToInsert;

        Property__c property = RI_TestUtility.createProperty(acct.Id);
        property.Property_Street__c = 'Street1';
        property.Property_Postal_Code__c = '10101';
        property.Property_State__c = 'GA';
        insert property;

        Carrier_Attribute__c carrierAttribute = RI_TestUtility.createCarrierAttribute(
            carrierAcct.Id,
            'SAFECO',
            'Homeowners',
            'GA'
        );
        insert carrierAttribute;

        Request__c request = RI_TestUtility.createCarrierAppointmentRequest(
            'GA',
            'Homeowners',
            carrierAcct.Id,
            employeeAcct.Id
        );
        insert request;

        Policy_Market_Share__c pms = RI_TestUtility.createPolicyMarketShare(carrierAcct.Id);
        pms.Policy_Type__c = 'Homeowners';
        pms.State__c = 'GA';
        insert pms;
    }

    @isTest
    static void testGetCarrierAttributeBaseQuery() {
        Test.startTest();
        String query = RI_RNQ_QueryHelper.getCarrierAttributeBaseQuery();
        System.assert(query.startsWith('SELECT Carrier__c'), 'Query should start with SELECT');
        Test.stopTest();
    }

    @isTest
    static void testFetchCarrierAttributesWithFilter() {
        RI_RNQ_CarrierAttributeDto dto = new RI_RNQ_CarrierAttributeDto();
        dto.stateCode = 'GA';
        dto.policyType = 'Homeowners';
        dto.carrierCodes = new List<String>{ 'SAFECO' };
        dto.policyDepartment = 'Personal';
        dto.raterAvailable = true;

        String baseQuery = RI_RNQ_QueryHelper.getCarrierAttributeBaseQuery();
        Test.startTest();
        List<Carrier_Attribute__c> result = RI_RNQ_QueryHelper.fetchCarrierAttributes(dto, baseQuery);
        System.assertNotEquals(0, result.size(), 'Expected at least one carrier attribute result');
        Test.stopTest();
    }

    @isTest
    static void testGetFirstHeaderLabel() {
        String lob = 'HOME';
        Test.startTest();
        String label = RI_RNQ_QueryHelper.getFirstHeaderLabel(lob);
        System.assert(String.isNotBlank(label), 'Label should not be blank');
        Test.stopTest();
    }

    @isTest
    static void testGetPropertyAssetFromAccount() {
        Account acct = [SELECT Id FROM Account LIMIT 1];
        Test.startTest();
        Id propertyId = RI_RNQ_QueryHelper.getPropertyAssetFromAccount(acct.Id);
        System.assertNotEquals(null, propertyId, 'Property ID should not be null');
        Test.stopTest();
    }

    @isTest
    static void testGetPropertyAssetFromAccountNullAccount() {
        Test.startTest();
        Id result = RI_RNQ_QueryHelper.getPropertyAssetFromAccount(null);
        System.assertEquals(null, result);
        Test.stopTest();
    }

    @isTest
    static void testGetEmployeeAccountIdOfUser() {
        Test.startTest();
        Id employeeAcctId = RI_RNQ_QueryHelper.getEmployeeAccountIdOfUser(UserInfo.getUserId());
        System.assertNotEquals(null, employeeAcctId, 'Employee account should not be null');
        Test.stopTest();
    }

    @isTest
    static void testGetEmployeeAccountIdNullUser() {
        Test.startTest();
        Id employeeAcctId = RI_RNQ_QueryHelper.getEmployeeAccountIdOfUser(null);
        System.assertEquals(null, employeeAcctId);
        Test.stopTest();
    }

    @isTest
    static void testGetAppointmentRequests() {
        List<Account> accounts = [
            SELECT Id, RecordType.DeveloperName
            FROM Account
            WHERE RecordType.DeveloperName IN ('Carrier_Broker_Billing_Company', 'Employee')
        ];

        Account carrierAcct;
        Account employeeAcct;

        for (Account acct : accounts) {
            if (acct.RecordType.DeveloperName == 'Carrier_Broker_Billing_Company') {
                carrierAcct = acct;
            } else if (acct.RecordType.DeveloperName == 'Employee') {
                employeeAcct = acct;
            }
        }

        // Safety check
        System.assertNotEquals(null, carrierAcct, 'Carrier account not found');
        System.assertNotEquals(null, employeeAcct, 'Employee account not found');

        Test.startTest();
        List<Request__c> requests = RI_RNQ_QueryHelper.getAppointmentRequests(
            new List<String>{ carrierAcct.Id },
            'Homeowners',
            'GA',
            employeeAcct.Id
        );
        System.assertEquals(1, requests.size(), 'Expected at least one request result');
        System.assertEquals(requests[0].Carrier_Name__c, carrierAcct.Id, 'Carrier account should be same');
        Test.stopTest();
    }

    @isTest
    static void testGetAppointmentRequestsNull() {
        Test.startTest();
        List<Request__c> requests = RI_RNQ_QueryHelper.getAppointmentRequests(
            new List<String>(),
            'Homeowners',
            'GA',
            null
        );
        System.assertEquals(0, requests.size(), 'Expected zero request result');
        Test.stopTest();
    }

    @isTest
    static void testGetPermissionSetId() {
        Test.startTest();
        Id psId = RI_RNQ_QueryHelper.getPermissionSetId('RNG_Back_Office_Permission');
        System.assertNotEquals(null, psId, 'Valid permission set should be present.');
        Test.stopTest();
    }

    @isTest
    static void testGetPermissionSetIdInvalid() {
        Test.startTest();
        Id psId = RI_RNQ_QueryHelper.getPermissionSetId('RNG_Test_Invalid_Permission');
        System.assertEquals(null, psId, 'Expected null as permission set is invalid.');
        Test.stopTest();
    }

    @isTest
    static void testGetPermissionSetAssignmentNull() {
        Test.startTest();
        List<PermissionSetAssignment> psAssignments = RI_RNQ_QueryHelper.getPermissionSetAssignment(null, null);
        System.assertEquals(0, psAssignments.size(), 'Expected zero permission set assignment result');
        Test.stopTest();
    }

    @isTest
    static void testGetPermissionSetAssignment() {
        Id currentUserId = UserInfo.getUserId();
        Id psId = RI_RNQ_QueryHelper.getPermissionSetId('RNG_Back_Office_Permission');

        PermissionSetAssignment addPermission = new PermissionSetAssignment();
        addPermission.AssigneeId = UserInfo.getUserId();
        addPermission.PermissionSetId = psId;
        insert addPermission;

        Test.startTest();
        List<PermissionSetAssignment> psAssignments = RI_RNQ_QueryHelper.getPermissionSetAssignment(
            UserInfo.getUserId(),
            psId
        );
        System.assertEquals(
            1,
            psAssignments.size(),
            'Expected one permission set assignment result as permission set is valid one.'
        );
        Test.stopTest();
    }

    @isTest
    static void testGetPolicyMarketShare() {
        // Get carrier account
        Account carrierAcct = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
            LIMIT 1
        ];

        Test.startTest();
        List<Policy_Market_Share__c> results = RI_RNQ_QueryHelper.getPolicyMarketShare(
            new List<String>{ carrierAcct.Id },
            'Homeowners',
            'GA'
        );
        Test.stopTest();

        // Verify results
        System.assertEquals(1, results.size(), 'Expected one Policy Market Share record');
        System.assertEquals(carrierAcct.Id, results[0].Account__c, 'Carrier account should match');
    }

    @isTest
    static void testGetPolicyMarketShareNoResults() {
        // Get carrier account
        Account carrierAcct = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
            LIMIT 1
        ];

        Test.startTest();
        // Different Policy type and state with no records
        List<Policy_Market_Share__c> results = RI_RNQ_QueryHelper.getPolicyMarketShare(
            new List<String>{ carrierAcct.Id },
            'Personal Auto',
            'FL'
        );
        Test.stopTest();

        // Verify results
        System.assertEquals(0, results.size(), 'Expected no Policy Market Share records');
    }
}
