@isTest
public class RI_QuoteSubmissionPayloadHelper_TEST {
    
    @isTest
    static void getValueFromPayloadMixedObject(){
        Map<String, Object> person1 = new Map<String, Object>{
            'firstName' => 'test',
            'lastName' => 'test'
        };
        Map<String, Object> person2 = new Map<String, Object>{
            'firstName' => 'test_2',
            'lastName' => 'test_2'
        };
        List<Map<String, Object>> personData = new List<Map<String, Object>>{ person1, person2 };
        Map<String, Object> policyData = new Map<String, Object>();
        policyData.put('insured', new Map<String, Object>{
            'persons' => personData
        });
        String acordPath1 = 'insured.persons[0].firstName';
        String acordPath2 = 'insured.persons[1].lastName';
        Test.startTest();
        {
            Object value1 = RI_QuoteSubmissionPayloadHelper.getValueFromPayload(policyData, acordPath1);
            System.assertEquals('test', value1, 'We should see the first name of first person in the list');
            Object value2 = RI_QuoteSubmissionPayloadHelper.getValueFromPayload(policyData, acordPath2);
            System.assertEquals('test_2', value2, 'We should see the first name of first person in the list');
        }
        Test.stopTest();
    }

    @isTest
    static void getValueFromPayloadArrayDump(){
        Map<String, Object> person1 = new Map<String, Object>{
            'firstName' => 'test',
            'lastName' => 'test'
        };
        Map<String, Object> person2 = new Map<String, Object>{
            'firstName' => 'test_2',
            'lastName' => 'test_2'
        };
        List<Map<String, Object>> personData = new List<Map<String, Object>>{ person1, person2 };
        Map<String, Object> policyData = new Map<String, Object>();
        policyData.put('insured', new Map<String, Object>{
            'persons' => personData
        });
        String acordPath1 = 'insured.persons[0]';
        Test.startTest();
        {
            List<Map<String, Object>> value1 = (List<Map<String, Object>>)RI_QuoteSubmissionPayloadHelper.getValueFromPayload(policyData, acordPath1);
            System.assertEquals(2, value1.size(), 'We should get all of the elements in the array back.');
        }
        Test.stopTest();
    }

    @isTest
    static void getValueFromPayloadAllMaps(){
        Map<String, Object> address = new Map<String, Object>{
            'address' => new Map<String, Object>{
                'line1' => '123 Sample Street'
            }
        };
        Map<String, Object> policyData = new Map<String, Object>();
        policyData.put('dwell', new Map<String, Object>{
            'location' => address
        });
        String acordPath1 = 'dwell.location.address';
        Test.startTest();
        {
            Object value1 = RI_QuoteSubmissionPayloadHelper.getValueFromPayload(policyData, acordPath1);
            System.assertEquals(
                new Map<String, Object>{
                    'line1' => '123 Sample Street'
                }, 
                value1, 
                'We should see the full address object from the payload');
        }
        Test.stopTest();
    }
    @isTest
    static void getValueFromPayloadTopLevel(){
        Map<String, Object> policyData = new Map<String, Object>();
        policyData.put('policy', new Map<String, Object>{
            'packageIndicator' => true
        });
        String acordPath1 = 'policy.packageIndicator';
        Test.startTest();
        {
            Object value1 = RI_QuoteSubmissionPayloadHelper.getValueFromPayload(policyData, acordPath1);
            System.assertEquals(
                true, 
                value1, 
                'We should get the indicator from the payload');
        }
        Test.stopTest();
    }
}