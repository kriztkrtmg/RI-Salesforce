/**
 * @description Guards against picklist drift between Lifecycle_Stage_Mapping__c and
 *              Communication_Automation__c. If someone adds a value to one picklist
 *              without adding it to the other, this test fails — surfacing the
 *              mismatch before it manifests as a runtime bug.
 *              Compares ACTIVE picklist values; inactive values are ignored.
 */
@IsTest
private class RI_LSMPicklistDrift_TEST {
    @IsTest
    static void lifecycleStagePicklistsAreInLockstep() {
        assertPicklistsConform('Lifecycle_Stage__c');
    }

    @IsTest
    static void periodPicklistsAreInLockstep() {
        assertPicklistsConform('Period__c');
    }

    @IsTest
    static void subMenuPicklistsAreInLockstep() {
        assertPicklistsConform('Sub_Menu__c');
    }

    private static void assertPicklistsConform(String fieldApiName) {
        Set<String> mappingValues = activeValuesOn('Lifecycle_Stage_Mapping__c', fieldApiName);
        Set<String> automationValues = activeValuesOn('Communication_Automation__c', fieldApiName);

        Set<String> onlyOnMapping = new Set<String>(mappingValues);
        onlyOnMapping.removeAll(automationValues);

        Set<String> onlyOnAutomation = new Set<String>(automationValues);
        onlyOnAutomation.removeAll(mappingValues);

        Assert.isTrue(
            onlyOnMapping.isEmpty(),
            fieldApiName +
                ' has values on Lifecycle_Stage_Mapping__c that are missing on Communication_Automation__c: ' +
                onlyOnMapping
        );
        Assert.isTrue(
            onlyOnAutomation.isEmpty(),
            fieldApiName +
                ' has values on Communication_Automation__c that are missing on Lifecycle_Stage_Mapping__c: ' +
                onlyOnAutomation
        );
    }

    private static Set<String> activeValuesOn(String objectApiName, String fieldApiName) {
        Schema.SObjectType sobjType = Schema.getGlobalDescribe().get(objectApiName);
        Schema.DescribeSObjectResult objDescribe = sobjType.getDescribe();
        Schema.SObjectField field = objDescribe.fields.getMap().get(fieldApiName);
        Set<String> values = new Set<String>();
        for (Schema.PicklistEntry entry : field.getDescribe().getPicklistValues()) {
            if (entry.isActive()) {
                values.add(entry.getValue());
            }
        }
        return values;
    }
}
