/**
 * @description Test class for RI_TemplateFilterUtil
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_TemplateFilterUtil_TEST {
    @IsTest
    static void testFilterCompatibleEmailTemplatesWithUserRecipient() {
        List<EmailTemplate> templates = [SELECT Id, Name FROM EmailTemplate LIMIT 5];
        if (templates.isEmpty()) {
            return; // Skip test if no templates available
        }

        List<Map<String, String>> templateList = new List<Map<String, String>>();
        for (EmailTemplate template : templates) {
            templateList.add(new Map<String, String>{ 'label' => template.Name, 'value' => template.Id });
        }

        Test.startTest();
        List<Map<String, String>> filtered = RI_TemplateFilterUtil.filterCompatibleEmailTemplates(
            templateList,
            'Primary Producer',
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertNotEquals(null, filtered, 'Filtered list should not be null');
        System.assert(filtered.size() <= templateList.size(), 'Filtered list should not be larger than original');
    }

    @IsTest
    static void testFilterCompatibleEmailTemplatesWithNullInputs() {
        Test.startTest();
        List<Map<String, String>> filtered = RI_TemplateFilterUtil.filterCompatibleEmailTemplates(
            null,
            'Primary Producer',
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertEquals(null, filtered, 'Should return null for null template list');
    }

    @IsTest
    static void testFilterCompatibleEmailTemplatesWithEmptyList() {
        Test.startTest();
        List<Map<String, String>> filtered = RI_TemplateFilterUtil.filterCompatibleEmailTemplates(
            new List<Map<String, String>>(),
            'Primary Producer',
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertNotEquals(null, filtered, 'Should return empty list, not null');
        System.assertEquals(0, filtered.size(), 'Should return empty list');
    }

    @IsTest
    static void testIsTemplateCompatibleWithContactFieldsForUser() {
        String templateContent = 'Hello [!Contact.FirstName], welcome!';

        Test.startTest();
        Boolean compatible = RI_TemplateFilterUtil.isTemplateCompatible(
            templateContent,
            'Primary Producer',
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertEquals(false, compatible, 'Should not be compatible - User recipient with Contact merge fields');
    }

    @IsTest
    static void testIsTemplateCompatibleWithUserFieldsForContact() {
        String templateContent = 'Hello [!User.FirstName], welcome!';

        Test.startTest();
        Boolean compatible = RI_TemplateFilterUtil.isTemplateCompatible(
            templateContent,
            'Primary Contact',
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertEquals(false, compatible, 'Should not be compatible - Contact recipient with User merge fields');
    }

    @IsTest
    static void testIsTemplateCompatibleWithPolicyFieldsForAccount() {
        String templateContent = 'Your policy [!VRNA__Policy__c.Name] is ready!';

        Test.startTest();
        Boolean compatible = RI_TemplateFilterUtil.isTemplateCompatible(templateContent, 'Primary Contact', 'Account');
        Test.stopTest();

        System.assertEquals(false, compatible, 'Should not be compatible - Account target with Policy merge fields');
    }

    @IsTest
    static void testIsTemplateCompatibleWithAccountFieldsForPolicy() {
        String templateContent = 'Hello [!Account.Name], your account is active!';

        Test.startTest();
        Boolean compatible = RI_TemplateFilterUtil.isTemplateCompatible(
            templateContent,
            'Primary Contact',
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertEquals(false, compatible, 'Should not be compatible - Policy target with Account merge fields');
    }

    @IsTest
    static void testIsTemplateCompatibleWithValidTemplate() {
        String templateContent = 'Hello [!Contact.FirstName], your policy [!VRNA__Policy__c.Name] is ready!';

        Test.startTest();
        Boolean compatible = RI_TemplateFilterUtil.isTemplateCompatible(
            templateContent,
            'Primary Contact',
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertEquals(true, compatible, 'Should be compatible - Contact recipient with Policy target');
    }

    @IsTest
    static void testIsTemplateCompatibleWithEmptyContent() {
        Test.startTest();
        Boolean compatible = RI_TemplateFilterUtil.isTemplateCompatible('', 'Primary Producer', 'Account');
        Test.stopTest();

        System.assertEquals(true, compatible, 'Empty template should be considered compatible');
    }

    @IsTest
    static void testGetEmailTemplateContent() {
        List<EmailTemplate> templates = [
            SELECT Id, Subject, HtmlValue, Body, Markup
            FROM EmailTemplate
            LIMIT 1
        ];

        if (templates.isEmpty()) {
            return; // Skip if no templates
        }

        Test.startTest();
        String content = RI_TemplateFilterUtil.getEmailTemplateContent(templates[0]);
        Test.stopTest();

        System.assertNotEquals(null, content, 'Content should not be null');
    }
}
