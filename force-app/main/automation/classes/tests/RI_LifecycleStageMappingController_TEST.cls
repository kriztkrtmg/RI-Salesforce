/**
 * @description Tests for RI_LifecycleStageMappingController. Covers:
 *              - whereClause composition (RT-only / status-only / both / neither)
 *              - directionLabel composition
 *              - inactive rows excluded from getLifecycleMappings()
 *              - DTO shape preserves all key fields
 */
@IsTest
private class RI_LifecycleStageMappingController_TEST {
    @TestSetup
    static void setup() {
        insert new List<Lifecycle_Stage_Mapping__c>{
            // Both filters present (the common case)
            buildRow(
                'New Business|Onboarding|New Customer|VRNA__Policy__c',
                'New Business',
                'Onboarding',
                'New Customer',
                'VRNA__Policy__c',
                'RecordType.DeveloperName = \'Written_PL\'',
                'VRNA__Status__c = \'New\'',
                'VRNA__Effective_Date__c',
                'Effective Date',
                'FROM',
                true
            ),
            // Only record-type filter (e.g. Sales/Prospecting rows)
            buildRow(
                'Sales|Prospecting|Pre-Qualification|VRNA__Policy__c',
                'Sales',
                'Prospecting',
                'Pre-Qualification',
                'VRNA__Policy__c',
                'RecordType.DeveloperName IN (\'VRNA__Prospective_PL\',\'VRNA__Prospective_P_C\')',
                null,
                'CreatedDate',
                'Added Date',
                'FROM',
                true
            ),
            // Neither filter (e.g. Events/Birthdays)
            buildRow(
                'Events|Birthdays||Contact',
                'Events',
                'Birthdays',
                null,
                'Contact',
                null,
                null,
                'Birthdate',
                'Contact Birthday Date',
                'FROM',
                true
            ),
            // BEFORE direction (Retention/Expiring)
            buildRow(
                'Retention|Expiring|Personal|VRNA__Policy__c',
                'Retention',
                'Expiring',
                'Personal',
                'VRNA__Policy__c',
                'RecordType.DeveloperName = \'VRNA__Written_PL\'',
                'VRNA__Status__c IN (\'New\',\'Renewal\',\'Rewritten\')',
                'VRNA__Expiration_Date__c',
                'Expiration Date',
                'BEFORE',
                true
            ),
            // Inactive — should never appear in DTOs
            buildRow(
                'Renewed|Renewal Onboarding|Personal|VRNA__Policy__c',
                'Renewed',
                'Renewal Onboarding',
                'Personal',
                'VRNA__Policy__c',
                'RecordType.DeveloperName = \'VRNA__Written_PL\'',
                'VRNA__Status__c = \'Renewal\'',
                'VRNA__Effective_Date__c',
                'Effective Date',
                'FROM',
                false
            )
        };
    }

    @IsTest
    static void getLifecycleMappings_returnsOnlyActive() {
        Test.startTest();
        List<RI_LifecycleStageMappingController.LifecycleMappingDTO> dtos = RI_LifecycleStageMappingController.getLifecycleMappings();
        Test.stopTest();

        Assert.areEqual(4, dtos.size(), 'Inactive Renewed row should be excluded');
        for (RI_LifecycleStageMappingController.LifecycleMappingDTO d : dtos) {
            Assert.areNotEqual('Renewed', d.lifecycleStage, 'Inactive Renewed row leaked into DTOs');
        }
    }

    @IsTest
    static void whereClause_composesBothFiltersWithAnd() {
        RI_LifecycleStageMappingController.LifecycleMappingDTO d = findByKey(
            RI_LifecycleStageMappingController.getLifecycleMappings(),
            'New Business|Onboarding|New Customer|VRNA__Policy__c'
        );
        Assert.areEqual(
            '(RecordType.DeveloperName = \'Written_PL\') AND (VRNA__Status__c = \'New\')',
            d.whereClause,
            'whereClause must AND-join both filters wrapped in parentheses'
        );
    }

    @IsTest
    static void whereClause_returnsRecordTypeFilterAloneWhenNoStatus() {
        RI_LifecycleStageMappingController.LifecycleMappingDTO d = findByKey(
            RI_LifecycleStageMappingController.getLifecycleMappings(),
            'Sales|Prospecting|Pre-Qualification|VRNA__Policy__c'
        );
        Assert.areEqual(
            'RecordType.DeveloperName IN (\'VRNA__Prospective_PL\',\'VRNA__Prospective_P_C\')',
            d.whereClause,
            'When only one filter is present it should not be wrapped in parentheses'
        );
    }

    @IsTest
    static void whereClause_isEmptyWhenNeitherFilterPresent() {
        RI_LifecycleStageMappingController.LifecycleMappingDTO d = findByKey(
            RI_LifecycleStageMappingController.getLifecycleMappings(),
            'Events|Birthdays||Contact'
        );
        Assert.areEqual('', d.whereClause, 'Birthday rows have no record-type/status filter');
    }

    @IsTest
    static void directionLabel_composesDirectionPlusLabel() {
        List<RI_LifecycleStageMappingController.LifecycleMappingDTO> dtos = RI_LifecycleStageMappingController.getLifecycleMappings();

        RI_LifecycleStageMappingController.LifecycleMappingDTO retention = findByKey(
            dtos,
            'Retention|Expiring|Personal|VRNA__Policy__c'
        );
        Assert.areEqual('BEFORE Expiration Date', retention.directionLabel);

        RI_LifecycleStageMappingController.LifecycleMappingDTO newBiz = findByKey(
            dtos,
            'New Business|Onboarding|New Customer|VRNA__Policy__c'
        );
        Assert.areEqual('FROM Effective Date', newBiz.directionLabel);
    }

    @IsTest
    static void dto_preservesAllKeyFields() {
        RI_LifecycleStageMappingController.LifecycleMappingDTO d = findByKey(
            RI_LifecycleStageMappingController.getLifecycleMappings(),
            'Events|Birthdays||Contact'
        );
        Assert.areEqual('Events|Birthdays||Contact', d.mappingKey);
        Assert.areEqual('Events', d.lifecycleStage);
        Assert.areEqual('Birthdays', d.period);
        Assert.areEqual(null, d.subMenu, 'Birthday row has no sub-menu');
        Assert.areEqual('Contact', d.targetObject);
        Assert.areEqual('Birthdate', d.anchorDateField);
        Assert.areEqual('Contact Birthday Date', d.anchorDateLabel);
        Assert.areEqual('FROM', d.direction);
    }

    private static RI_LifecycleStageMappingController.LifecycleMappingDTO findByKey(
        List<RI_LifecycleStageMappingController.LifecycleMappingDTO> dtos,
        String key
    ) {
        for (RI_LifecycleStageMappingController.LifecycleMappingDTO d : dtos) {
            if (d.mappingKey == key) {
                return d;
            }
        }
        Assert.fail('No DTO found for mappingKey ' + key);
        return null;
    }

    private static Lifecycle_Stage_Mapping__c buildRow(
        String key,
        String stage,
        String period,
        String subMenu,
        String targetObject,
        String rtFilter,
        String statusFilter,
        String anchorField,
        String anchorLabel,
        String direction,
        Boolean active
    ) {
        return new Lifecycle_Stage_Mapping__c(
            Mapping_Key__c = key,
            Lifecycle_Stage__c = stage,
            Period__c = period,
            Sub_Menu__c = subMenu,
            Target_Object__c = targetObject,
            Record_Type_Filter__c = rtFilter,
            Status_Filter__c = statusFilter,
            Anchor_Date_Field__c = anchorField,
            Anchor_Date_Label__c = anchorLabel,
            Direction__c = direction,
            Is_Active__c = active
        );
    }
}
