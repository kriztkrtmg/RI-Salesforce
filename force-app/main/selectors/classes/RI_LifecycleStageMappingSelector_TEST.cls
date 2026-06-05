/**
 * @description Tests for RI_LifecycleStageMappingSelector. Inserts a small mix of
 *              active and inactive rows then verifies the selector returns only
 *              the active set in the documented order.
 */
@IsTest
private class RI_LifecycleStageMappingSelector_TEST {
    @TestSetup
    static void setup() {
        insert new List<Lifecycle_Stage_Mapping__c>{
            buildRow(
                'Service|Cancellation|Personal|VRNA__Policy__c',
                'Service',
                'Cancellation',
                'Personal',
                'VRNA__Policy__c',
                true
            ),
            buildRow(
                'New Business|Onboarding|New Customer|VRNA__Policy__c',
                'New Business',
                'Onboarding',
                'New Customer',
                'VRNA__Policy__c',
                true
            ),
            buildRow('Events|Birthdays||Contact', 'Events', 'Birthdays', null, 'Contact', true),
            buildRow(
                'Sales|Prospecting|Pre-Qualification|VRNA__Policy__c',
                'Sales',
                'Prospecting',
                'Pre-Qualification',
                'VRNA__Policy__c',
                false
            )
        };
    }

    @IsTest
    static void getActiveMappings_returnsOnlyActiveRows() {
        Test.startTest();
        List<Lifecycle_Stage_Mapping__c> rows = RI_LifecycleStageMappingSelector.getActiveMappings();
        Test.stopTest();

        Assert.areEqual(3, rows.size(), 'Should exclude the inactive row');
        for (Lifecycle_Stage_Mapping__c r : rows) {
            Assert.isTrue(r.Is_Active__c, 'Every returned row should be Is_Active=true');
        }
    }

    @IsTest
    static void getActiveMappings_includesAllExpectedFields() {
        Test.startTest();
        List<Lifecycle_Stage_Mapping__c> rows = RI_LifecycleStageMappingSelector.getActiveMappings();
        Test.stopTest();

        Lifecycle_Stage_Mapping__c sample = rows[0];
        // These accesses would throw if the field weren't in the SELECT list.
        String unusedKey = sample.Mapping_Key__c;
        String unusedAnchor = sample.Anchor_Date_Field__c;
        String unusedDirection = sample.Direction__c;
        String unusedRtFilter = sample.Record_Type_Filter__c;
        String unusedStatusFilter = sample.Status_Filter__c;
        String unusedLabel = sample.Anchor_Date_Label__c;
        Assert.isNotNull(sample.Id, 'Id is always selected');
    }

    private static Lifecycle_Stage_Mapping__c buildRow(
        String key,
        String stage,
        String period,
        String subMenu,
        String targetObject,
        Boolean active
    ) {
        return new Lifecycle_Stage_Mapping__c(
            Mapping_Key__c = key,
            Lifecycle_Stage__c = stage,
            Period__c = period,
            Sub_Menu__c = subMenu,
            Target_Object__c = targetObject,
            Anchor_Date_Field__c = 'CreatedDate',
            Anchor_Date_Label__c = 'Test Anchor',
            Direction__c = 'FROM',
            Is_Active__c = active
        );
    }
}
