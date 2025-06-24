@isTest
public class RI_CoverageMapperUtility_TEST {
    @isTest
    static void testTransformSalesforceToQuotingToolValuePercentageType() {
        // Setup
        Map<String, RI_QuestionWrapper> questionMap = new Map<String, RI_QuestionWrapper>();

        // Create main question wrapper
        RI_QuestionWrapper mainQuestion = new RI_QuestionWrapper();
        mainQuestion.inputType = 'PERCENTAGE';
        mainQuestion.maxValue = 100;
        mainQuestion.minValue = 0;
        questionMap.put('TEST_QUESTION', mainQuestion);

        // Create dependent question wrapper
        RI_QuestionWrapper dependentQuestion = new RI_QuestionWrapper();
        dependentQuestion.answer = 1000;
        questionMap.put('SAGEPLHOME0106', dependentQuestion);

        // Test
        Test.startTest();
        String result = RI_CoverageMapperUtility.transformSalesforceToQuotingToolValue(
            '500',
            'TEST_QUESTION',
            questionMap
        );
        Test.stopTest();

        // Assert
        System.assertEquals('50', result, 'Should convert 500 out of 1000 to 50%');
    }

    @isTest
    static void testTransformSalesforceToQuotingToolValueListType() {
        // Setup
        Map<String, RI_QuestionWrapper> questionMap = new Map<String, RI_QuestionWrapper>();
        RI_QuestionWrapper questionWrapper = new RI_QuestionWrapper();
        questionWrapper.inputType = 'LIST';

        List<RI_ChoiceWrapper> choices = new List<RI_ChoiceWrapper>();
        RI_ChoiceWrapper choice1 = new RI_ChoiceWrapper();
        choice1.code = '24000,300';
        choices.add(choice1);

        RI_ChoiceWrapper choice2 = new RI_ChoiceWrapper();
        choice2.code = '25000,400';
        choices.add(choice2);

        questionWrapper.choices = choices;
        questionMap.put('TEST_QUESTION', questionWrapper);

        // Test
        Test.startTest();
        String result = RI_CoverageMapperUtility.transformSalesforceToQuotingToolValue(
            '24500,350',
            'TEST_QUESTION',
            questionMap
        );
        Test.stopTest();

        // Assert
        System.assertEquals('24000,300', result, 'Should find nearest choice');
    }

    @isTest
    static void testTransformSalesforceToQuotingToolValueBooleanType() {
        // Setup
        Map<String, RI_QuestionWrapper> questionMap = new Map<String, RI_QuestionWrapper>();
        RI_QuestionWrapper questionWrapper = new RI_QuestionWrapper();
        questionWrapper.inputType = 'BOOLEAN';
        questionMap.put('TEST_QUESTION', questionWrapper);

        // Test
        Test.startTest();
        String result1 = RI_CoverageMapperUtility.transformSalesforceToQuotingToolValue(
            'yes',
            'TEST_QUESTION',
            questionMap
        );
        String result2 = RI_CoverageMapperUtility.transformSalesforceToQuotingToolValue(
            'no',
            'TEST_QUESTION',
            questionMap
        );
        String result3 = RI_CoverageMapperUtility.transformSalesforceToQuotingToolValue(
            'invalid',
            'TEST_QUESTION',
            questionMap
        );
        Test.stopTest();

        // Assert
        System.assertEquals('true', result1, 'Should convert yes to true');
        System.assertEquals('false', result2, 'Should convert no to false');
        System.assertEquals(null, result3, 'Should return null for invalid boolean value');
    }

    @isTest
    static void testTransformSalesforceToQuotingToolValueCurrencyType() {
        // Setup
        Map<String, RI_QuestionWrapper> questionMap = new Map<String, RI_QuestionWrapper>();
        RI_QuestionWrapper questionWrapper = new RI_QuestionWrapper();
        questionWrapper.inputType = 'CURRENCY';
        questionMap.put('TEST_QUESTION', questionWrapper);

        // Test
        Test.startTest();
        String result = RI_CoverageMapperUtility.transformSalesforceToQuotingToolValue(
            '1000.50',
            'TEST_QUESTION',
            questionMap
        );
        Test.stopTest();

        // Assert
        System.assertEquals('1000.50', result, 'Should return original currency value');
    }

    @isTest
    static void testHandlePercentageTypeWithMaxMinValues() {
        // Setup
        Map<String, RI_QuestionWrapper> questionMap = new Map<String, RI_QuestionWrapper>();

        RI_QuestionWrapper mainQuestion = new RI_QuestionWrapper();
        mainQuestion.inputType = 'PERCENTAGE';
        mainQuestion.maxValue = 80;
        mainQuestion.minValue = 20;
        questionMap.put('TEST_QUESTION', mainQuestion);

        RI_QuestionWrapper dependentQuestion = new RI_QuestionWrapper();
        dependentQuestion.answer = 1000;
        questionMap.put('SAGEPLHOME0106', dependentQuestion);

        // Test
        Test.startTest();
        String result1 = RI_CoverageMapperUtility.transformSalesforceToQuotingToolValue(
            '1000',
            'TEST_QUESTION',
            questionMap
        ); // Should be capped at 80%
        String result2 = RI_CoverageMapperUtility.transformSalesforceToQuotingToolValue(
            '100',
            'TEST_QUESTION',
            questionMap
        ); // Should be capped at 20%
        Test.stopTest();

        // Assert
        System.assertEquals('80', result1, 'Should cap at max percentage');
        System.assertEquals('20', result2, 'Should cap at min percentage');
    }

    @isTest
    static void testFindNearestChoice() {
        // Setup
        List<String> choices = new List<String>{ '24000,300', '25000,400', '26000,500' };

        // Test
        Test.startTest();
        String result1 = RI_CoverageMapperUtility.findNearestChoice('24500,350', choices);
        String result2 = RI_CoverageMapperUtility.findNearestChoice('invalid', choices);
        String result3 = RI_CoverageMapperUtility.findNearestChoice('', choices);
        Test.stopTest();

        // Assert
        System.assertEquals('24000,300', result1, 'Should find nearest choice');
        System.assertEquals(null, result2, 'Should return null for invalid input');
        System.assertEquals(null, result3, 'Should return null for empty input');
    }

    @isTest
    static void testConvertToPercentage() {
        // Test
        Test.startTest();
        Integer result1 = RI_CoverageMapperUtility.convertToPercentage('500', '1000');
        Integer result2 = RI_CoverageMapperUtility.convertToPercentage('500', '');
        Integer result3 = RI_CoverageMapperUtility.convertToPercentage('500', null);
        Test.stopTest();

        // Assert
        System.assertEquals(50, result1, 'Should convert to correct percentage');
        System.assertEquals(null, result2, 'Should return null for empty total value');
        System.assertEquals(null, result3, 'Should return null for null total value');
    }
}
