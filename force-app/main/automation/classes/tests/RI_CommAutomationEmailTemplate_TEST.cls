/**
 * @description Test class for RI_CommAutomationEmailTemplateHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationEmailTemplate_TEST {
    @IsTest
    static void testGetEmailTemplatesOrdering() {
        // Create multiple test email templates to test ordering
        List<EmailTemplate> templates = new List<EmailTemplate>();
        String lifecycleStage = 'Prospective';
        Id folderId = RI_EmailTemplateFolderUtility.getFolderByLifecycleStage(lifecycleStage);

        templates.add(
            new EmailTemplate(
                Name = 'Zebra Template',
                DeveloperName = 'Zebra_Template',
                Subject = 'Zebra Subject',
                Body = 'Zebra Body',
                TemplateType = 'text',
                IsActive = true,
                FolderId = folderId
            )
        );

        templates.add(
            new EmailTemplate(
                Name = 'Alpha Template',
                DeveloperName = 'Alpha_Template',
                Subject = 'Alpha Subject',
                Body = 'Alpha Body',
                TemplateType = 'text',
                IsActive = true,
                FolderId = folderId
            )
        );

        templates.add(
            new EmailTemplate(
                Name = 'Beta Template',
                DeveloperName = 'Beta_Template',
                Subject = 'Beta Subject',
                Body = 'Beta Body',
                TemplateType = 'text',
                IsActive = true,
                FolderId = folderId
            )
        );

        insert templates;

        Test.startTest();

        List<Map<String, String>> result = RI_CommAutomationEmailTemplateHelper.getEmailTemplates(lifecycleStage);

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return a list of email templates');
        System.assert(result.size() >= 3, 'Should return at least 3 templates');

        // Find our test templates in the result and verify they are ordered
        List<String> testTemplateNames = new List<String>{ 'Alpha Template', 'Beta Template', 'Zebra Template' };
        List<String> foundTemplateNames = new List<String>();

        for (Map<String, String> template : result) {
            String templateName = template.get('label');
            if (testTemplateNames.contains(templateName)) {
                foundTemplateNames.add(templateName);
            }
        }

        // Verify that our test templates are found (order may vary due to existing templates)
        System.assert(foundTemplateNames.size() >= 3, 'Should find at least 3 test templates');

        // Check that the templates are ordered alphabetically within the found templates
        Boolean isOrdered = true;
        for (Integer i = 1; i < foundTemplateNames.size(); i++) {
            if (foundTemplateNames[i - 1] > foundTemplateNames[i]) {
                isOrdered = false;
                break;
            }
        }
        System.assert(isOrdered, 'Found templates should be ordered alphabetically');
    }

    @IsTest
    static void testGetEmailTemplatesAllTemplates() {
        // Get any existing email folder
        String lifecycleStage = 'Prospective';
        Id folderId = RI_EmailTemplateFolderUtility.getFolderByLifecycleStage(lifecycleStage);

        if (folderId != null) {
            // Create a template in an existing folder
            EmailTemplate testTemplate = new EmailTemplate(
                Name = 'Test Template',
                DeveloperName = 'Test_Template',
                Subject = 'Test Subject',
                Body = 'Test Body',
                TemplateType = 'text',
                IsActive = true,
                FolderId = folderId
            );
            insert testTemplate;

            Test.startTest();
            List<Map<String, String>> result = RI_CommAutomationEmailTemplateHelper.getEmailTemplates(lifecycleStage);
            Test.stopTest();

            // Verify template is returned (since we're now returning all active templates)
            Boolean foundTestTemplate = false;

            for (Map<String, String> template : result) {
                if (template.get('label') == 'Test Template') {
                    foundTestTemplate = true;
                    break;
                }
            }

            Assert.isTrue(foundTestTemplate, 'Should find the test template');
        }
    }
}
