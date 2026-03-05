/**
 * @description Test class for RI_OutreachPostRequest
 */
@IsTest
private class RI_OutreachPostRequest_TEST {
    @IsTest
    static void constructor_defaults() {
        RI_OutreachPostRequest req = new RI_OutreachPostRequest();
        System.assertNotEquals(null, req.agent, 'agent should be initialized');
        System.assertNotEquals(null, req.contact, 'contact should be initialized');
        System.assertNotEquals(null, req.templates, 'templates should be initialized');
        System.assertEquals(0, req.templates.size(), 'templates should be empty list');
    }

    @IsTest
    static void mapOutreachToPostRequest_withPolicy() {
        User runUser = [
            SELECT Id, FirstName, LastName, Email, Phone
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];
        Account acc = RI_TestUtility.createAccount('TestAccount');
        acc.VRNA__First_Name__c = 'First';
        acc.VRNA__Last_Name__c = 'Last';
        acc.VRNA__Email__c = 'lead@test.com';
        acc.Phone = '5551234567';
        insert acc;
        Contact con = RI_TestUtility.createContact();
        con.AccountId = acc.Id;
        con.Email = 'contact@test.com';
        insert con;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Policy_Type__c = 'Homeowners';
        insert policy;
        Outreach__c outreach = RI_TestUtility.createOutreach();
        outreach.Account__c = acc.Id;
        outreach.Contact__c = con.Id;
        outreach.Policy__c = policy.Id;
        outreach.Insurance_Type__c = 'Personal';
        outreach.Product_Type__c = 'Home;Auto';
        outreach.FlowType__c = 'OUTREACH';
        insert outreach;

        RI_OutreachPostRequest result = RI_OutreachPostRequest.mapOutreachToPostRequest(runUser, acc, con, outreach);

        System.assertNotEquals(null, result, 'result should not be null');
        System.assertEquals(acc.Id, result.leadId, 'leadId should be account id');
        System.assertEquals(outreach.Policy__c, result.parentId, 'parentId should be policy id');
        System.assertEquals('POLICY', result.parentType, 'parentType should be POLICY');
        System.assertEquals(outreach.Policy__c, result.opportunityId, 'opportunityId should be policy id');
        System.assertEquals('Personal', result.type, 'type should match Insurance_Type__c');
        System.assertEquals('OUTREACH', result.flowType, 'flowType should match');
        System.assertEquals(outreach.Id, result.outreachRequestId, 'outreachRequestId should match');
        System.assertEquals('Homeowners', result.policyType, 'policyType should match policy');
        System.assertNotEquals(null, result.agent, 'agent should be set');
        System.assertEquals(runUser.FirstName, result.agent.firstName, 'agent firstName should match');
        System.assertEquals(runUser.Email, result.agent.email, 'agent email should match');
        System.assertNotEquals(null, result.contact, 'contact should be set');
        System.assertEquals(con.Email, result.contact.email, 'contact email should come from vrnaContact');
        System.assertEquals(2, result.templates.size(), 'should have two product types');
        System.assertEquals('Home', result.templates[0].name, 'first template name');
        System.assertEquals('Auto', result.templates[1].name, 'second template name');
        System.assertEquals(String.valueOf(policy.Id), result.templates[0].id, 'template id should be policy id');
    }

    @IsTest
    static void mapOutreachToPostRequest_withoutPolicy() {
        User runUser = [
            SELECT Id, FirstName, LastName, Email, Phone
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];
        Account acc = RI_TestUtility.createAccount('TestAccount');
        acc.VRNA__First_Name__c = 'First';
        acc.VRNA__Last_Name__c = 'Last';
        acc.VRNA__Email__c = 'lead@test.com';
        insert acc;
        Contact con = RI_TestUtility.createContact();
        con.AccountId = acc.Id;
        con.Email = 'contact@test.com';
        insert con;
        Outreach__c outreach = RI_TestUtility.createOutreach();
        outreach.Account__c = acc.Id;
        outreach.Contact__c = con.Id;
        outreach.Policy__c = null;
        outreach.Insurance_Type__c = 'Commercial';
        outreach.Product_Type__c = 'General Liability';
        outreach.FlowType__c = 'OUTREACH';
        insert outreach;

        RI_OutreachPostRequest result = RI_OutreachPostRequest.mapOutreachToPostRequest(runUser, acc, con, outreach);

        System.assertEquals(acc.Id, result.leadId, 'leadId should be account id');
        System.assertEquals(acc.Id, result.parentId, 'parentId should be account id when no policy');
        System.assertEquals('ACCOUNT', result.parentType, 'parentType should be ACCOUNT');
        System.assertEquals(null, result.opportunityId, 'opportunityId should be null');
        System.assertEquals(null, result.policyType, 'policyType should be null');
        System.assertEquals(1, result.templates.size(), 'should have one product type');
        System.assertEquals('General Liability', result.templates[0].name, 'template name');
        System.assertEquals(null, result.templates[0].id, 'template id should be null when no policy');
    }

    @IsTest
    static void mapOutreachToPostRequest_nullContactUsesAccountEmail() {
        User runUser = [
            SELECT Id, FirstName, LastName, Email, Phone
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];
        Account acc = RI_TestUtility.createAccount('TestAccount');
        acc.VRNA__First_Name__c = 'First';
        acc.VRNA__Last_Name__c = 'Last';
        acc.VRNA__Email__c = 'accountonly@test.com';
        insert acc;
        Contact con = RI_TestUtility.createContact();
        con.AccountId = acc.Id;
        con.Email = 'contact@test.com';
        insert con;
        Outreach__c outreach = RI_TestUtility.createOutreach();
        outreach.Account__c = acc.Id;
        outreach.Contact__c = con.Id;
        outreach.Policy__c = null;
        outreach.Product_Type__c = null;
        insert outreach;

        RI_OutreachPostRequest result = RI_OutreachPostRequest.mapOutreachToPostRequest(runUser, acc, null, outreach);

        System.assertEquals(
            acc.VRNA__Email__c,
            result.contact.email,
            'contact email should fall back to account when vrnaContact is null'
        );
        System.assertEquals(0, result.templates.size(), 'templates should be empty when Product_Type__c is blank');
    }
}
