/**
 * @description Test class for RI_CommAutomationEmailTemplateHelper
 * @author Binod Mishra
 * @date 2024
 */
@IsTest
private class RI_CommAutoEmailTemplateHelper_TEST {
    @IsTest
    static void testGetEmailTemplatesOrdering() {
        // Create multiple test email templates to test ordering
        String lifecycleStage = 'Prospective';
        List<EmailTemplate> templates = new List<EmailTemplate>();

        Id folderId = RI_EmailTemplateFolderUtility.getFolderByLifecycleStage(lifecycleStage);

        EmailTemplate zebraTemplate = RI_TestUtility.createEmailTemplate(
            'Zebra Template',
            'Zebra Subject',
            'Zebra Body'
        );
        zebraTemplate.FolderId = folderId;
        zebraTemplate.TemplateType = 'text';
        templates.add(zebraTemplate);

        EmailTemplate alphaTemplate = RI_TestUtility.createEmailTemplate(
            'Alpha Template',
            'Alpha Subject',
            'Alpha Body'
        );
        alphaTemplate.FolderId = folderId;
        alphaTemplate.TemplateType = 'text';
        templates.add(alphaTemplate);

        EmailTemplate betaTemplate = RI_TestUtility.createEmailTemplate('Beta Template', 'Beta Subject', 'Beta Body');
        betaTemplate.FolderId = folderId;
        betaTemplate.TemplateType = 'text';
        templates.add(betaTemplate);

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
}
