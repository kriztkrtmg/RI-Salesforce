@IsTest
private class RI_QuoteSubmissionPayloadGen_TEST {
    @IsTest
    static void testDeepMerge() {
        // 1. Setup original map
        Map<String, Object> originalMap = new Map<String, Object>{
            'stringKey' => 'originalValue',
            'intKey' => 1,
            'nestedMap' => new Map<String, Object>{
                'nestedString' => 'originalNested',
                'deeplyNestedMap' => new Map<String, Object>{
                    'deepKey' => 'deepValue'
                }
            },
            'listKey' => new List<Object>{'a', 'b'}
        };

        // 2. Setup new map to merge
        Map<String, Object> newMap = new Map<String, Object>{
            'stringKey' => 'newValue', // Overwrite existing
            'newKey' => 'aNewValue', // Add new key
            'nestedMap' => new Map<String, Object>{
                'nestedString' => 'newNested', // Overwrite nested
                'newNestedKey' => 'aNewNestedValue', // Add new nested key
                'deeplyNestedMap' => new Map<String, Object>{
                    'anotherDeepKey' => 'anotherDeepValue' // Add to deeply nested
                }
            },
            'listKey' => new List<Object>{'c'} // Overwrite list
        };

        // 3. Perform deep merge
        Test.startTest();
        Map<String, Object> result = RI_QuoteSubmissionPayloadGenerator.deepMerge(originalMap, newMap);
        Test.stopTest();

        // 4. Assertions
        System.assertEquals('newValue', result.get('stringKey'), 'Should overwrite existing value');
        System.assertEquals(1, result.get('intKey'), 'Should keep original value');
        System.assertEquals('aNewValue', result.get('newKey'), 'Should add new value');
        
        Map<String, Object> nestedResult = (Map<String, Object>)result.get('nestedMap');
        System.assertEquals('newNested', nestedResult.get('nestedString'), 'Should overwrite nested value');
        System.assertEquals('aNewNestedValue', nestedResult.get('newNestedKey'), 'Should add new nested value');

        Map<String, Object> deeplyNestedResult = (Map<String, Object>)nestedResult.get('deeplyNestedMap');
        System.assertEquals('deepValue', deeplyNestedResult.get('deepKey'), 'Should keep original deep value');
        System.assertEquals('anotherDeepValue', deeplyNestedResult.get('anotherDeepKey'), 'Should add new deep value');
        
        List<Object> listResult = (List<Object>)result.get('listKey');
        System.assertEquals(1, listResult.size(), 'List should be overwritten');
        System.assertEquals('c', listResult[0], 'List item should be overwritten');
    }
} 