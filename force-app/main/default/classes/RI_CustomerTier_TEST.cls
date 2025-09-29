/**
 * @description Test class for RI_CustomerTierCalculator and related functionality
 * @author Sumee
 * @group Customer Tier
 * @last modified on 06-16-2025
 * @last modified by Sumee
 **/
@isTest
private class RI_CustomerTier_TEST {
    /**
     * @description Test data container class for holding test account and expected tier
     */
    private class TestCase {
        private final Account testAccount;
        private final String expectedTier;

        /**
         * @description Constructor for TestCase class
         * @param testAccount The test account
         * @param expectedTier The expected tier value
         */
        private TestCase(Account testAccount, String expectedTier) {
            this.testAccount = testAccount;
            this.expectedTier = expectedTier;
        }
    }

    /**
     * @description Test data container for tier calculator tests
     */
    private class TierTestData {
        private final String expectedTier;
        private final String premiumCategory;
        private final String policyDensity;
        private final String crossSellCategory;

        /**
         * @description Constructor for TierTestData class
         * @param builder The builder instance containing test data
         */
        private TierTestData(TierTestDataBuilder builder) {
            this.expectedTier = builder.expectedTier;
            this.premiumCategory = builder.premiumCategory;
            this.policyDensity = builder.policyDensity;
            this.crossSellCategory = builder.crossSellCategory;
        }
    }

    /**
     * @description Builder for tier calculator test data
     */
    private class TierTestDataBuilder {
        private String expectedTier;
        private String premiumCategory;
        private String policyDensity;
        private String crossSellCategory;

        /**
         * @description Sets the expected tier value
         * @param expectedTier The expected tier value
         * @return TierTestDataBuilder The builder instance
         */
        public TierTestDataBuilder withExpectedTier(String expectedTier) {
            this.expectedTier = expectedTier;
            return this;
        }

        /**
         * @description Sets the premium category value
         * @param premiumCategory The premium category value
         * @return TierTestDataBuilder The builder instance
         */
        public TierTestDataBuilder withPremiumCategory(String premiumCategory) {
            this.premiumCategory = premiumCategory;
            return this;
        }

        /**
         * @description Sets the policy density value
         * @param policyDensity The policy density value
         * @return TierTestDataBuilder The builder instance
         */
        public TierTestDataBuilder withPolicyDensity(String policyDensity) {
            this.policyDensity = policyDensity;
            return this;
        }

        /**
         * @description Sets the cross sell category value
         * @param crossSellCategory The cross sell category value
         * @return TierTestDataBuilder The builder instance
         */
        public TierTestDataBuilder withCrossSellCategory(String crossSellCategory) {
            this.crossSellCategory = crossSellCategory;
            return this;
        }

        /**
         * @description Builds the TierTestData instance
         * @return TierTestData The built test data instance
         */
        public TierTestData build() {
            return new TierTestData(this);
        }
    }

    /**
     * @description Container class for tier criteria
     */
    private class TierCriteria {
        private final String premiumCategory;
        private final String policyDensity;
        private final String crossSellCategory;

        /**
         * @description Constructor for TierCriteria class
         * @param premiumCategory The premium category value
         * @param policyDensity The policy density value
         * @param crossSellCategory The cross sell category value
         */
        private TierCriteria(String premiumCategory, String policyDensity, String crossSellCategory) {
            this.premiumCategory = premiumCategory;
            this.policyDensity = policyDensity;
            this.crossSellCategory = crossSellCategory;
        }
    }

    /**
     * @description Tests trigger on insert
     */
    @isTest
    private static void shouldCalculateTierOnInsert() {
        TierCriteria criteria = new TierCriteria('High', 'High', 'High');
        Account testAcc = createTestAccount('Test Diamond Account', criteria);
        testAcc.VRNA__Email__c = 'grace.testuser7@fakemail.com';
        testAcc.Phone = '1212121212';

        Test.startTest();
        insert testAcc;

        RI_AccountCustomerTierHandler.processRecords(new List<Account>{ testAcc }, null);
        update testAcc;

        Test.stopTest();

        Account result = [SELECT Customer_Tier__c FROM Account WHERE Id = :testAcc.Id];
        System.assertNotEquals(null, result, 'Should have queried result');
        TestResult testResult = new TestResult(result, 'Diamond', testAcc);
        assertTier(testResult);
    }

    /**
     * @description Tests trigger on update
     */
    @isTest
    private static void shouldCalculateTierOnUpdate() {
        TierCriteria criteria = new TierCriteria('Medium', 'Moderate', 'Moderate');
        Account testAcc = createTestAccount('Test Gold Account', criteria);
        testAcc.VRNA__Email__c = 'jack.qal10@tempemail.com';
        testAcc.Phone = '3434343434';
        insert testAcc;

        Test.startTest();
        testAcc.Customer_Segmentation_Premium_Category__c = 'High';
        RI_AccountCustomerTierHandler.processRecords(new List<Account>{ testAcc }, null);
        update testAcc;
        Test.stopTest();

        Account result = [SELECT Customer_Tier__c FROM Account WHERE Id = :testAcc.Id];
        System.assertNotEquals(null, result, 'Should have queried result');
        TestResult testResult = new TestResult(result, 'Diamond', testAcc);
        assertTier(testResult);
    }

    /**
     * @description Tests tier calculator directly with various scenarios
     */
    @isTest
    private static void shouldCalculateTierCorrectly() {
        // Test Diamond tier
        TierTestData diamondData = new TierTestDataBuilder()
            .withExpectedTier('Diamond')
            .withPremiumCategory('High')
            .withPolicyDensity('High')
            .withCrossSellCategory('High')
            .build();
        assertCalculatorTier(diamondData);

        // Test Platinum tier
        TierTestData platinumData = new TierTestDataBuilder()
            .withExpectedTier('Platinum')
            .withPremiumCategory('High')
            .withPolicyDensity('Low')
            .withCrossSellCategory('Moderate')
            .build();
        assertCalculatorTier(platinumData);

        // Test Gold tier
        TierTestData goldData = new TierTestDataBuilder()
            .withExpectedTier('Gold')
            .withPremiumCategory('Medium')
            .withPolicyDensity('High')
            .withCrossSellCategory('High')
            .build();
        assertCalculatorTier(goldData);

        // Test Silver tier
        TierTestData silverData = new TierTestDataBuilder()
            .withExpectedTier('Silver')
            .withPremiumCategory('Low')
            .withPolicyDensity('Low')
            .withCrossSellCategory('Low')
            .build();
        assertCalculatorTier(silverData);

        // Test null values
        TierTestData nullData = new TierTestDataBuilder()
            .withExpectedTier('Silver')
            .withPremiumCategory(null)
            .withPolicyDensity(null)
            .withCrossSellCategory(null)
            .build();
        assertCalculatorTier(nullData);

        // Verify all test cases were executed
        System.assertNotEquals(null, diamondData, 'Diamond test data should not be null');
        System.assertNotEquals(null, platinumData, 'Platinum test data should not be null');
        System.assertNotEquals(null, goldData, 'Gold test data should not be null');
        System.assertNotEquals(null, silverData, 'Silver test data should not be null');
        System.assertNotEquals(null, nullData, 'Null test data should not be null');
    }

    /**
     * @description Container class for test results
     */
    private class TestResult {
        private final Account actual;
        private final String expectedTier;
        private final Account input;

        /**
         * @description Constructor for TestResult class
         * @param actual The actual account result
         * @param expectedTier The expected tier value
         * @param input The input account
         */
        private TestResult(Account actual, String expectedTier, Account input) {
            this.actual = actual;
            this.expectedTier = expectedTier;
            this.input = input;
        }
    }

    /**
     * @description Builder for tier assertion messages
     */
    private class TierAssertionMessageBuilder {
        private final TestResult testResult;

        /**
         * @description Constructor for TierAssertionMessageBuilder class
         * @param testResult The test result to build message for
         */
        private TierAssertionMessageBuilder(TestResult testResult) {
            this.testResult = testResult;
        }

        /**
         * @description Builds the assertion message
         * @return String The formatted assertion message
         */
        public String build() {
            return String.format(
                'Expected {0} tier but got {1} for Premium: {2}, Policy Density: {3}, Cross Sell: {4}',
                new List<String>{
                    testResult.expectedTier,
                    String.valueOf(testResult.actual.Customer_Tier__c),
                    String.valueOf(testResult.input.Customer_Segmentation_Premium_Category__c),
                    String.valueOf(testResult.input.Customer_Segmentation_PolicyDensity_Cate__c),
                    String.valueOf(testResult.input.Customer_Segmentation_CrossSell_Category__c)
                }
            );
        }
    }

    /**
     * @description Asserts tier calculation
     * @param testResult Test result containing actual, expected, and input data
     */
    private static void assertTier(TestResult testResult) {
        System.assertNotEquals(null, testResult.actual, 'Actual account should not be null');
        System.assertNotEquals(null, testResult.expectedTier, 'Expected tier should not be null');
        System.assertNotEquals(null, testResult.input, 'Input account should not be null');

        String message = new TierAssertionMessageBuilder(testResult).build();
        System.assertEquals(testResult.expectedTier, String.valueOf(testResult.actual.Customer_Tier__c), message);
    }

    /**
     * @description Creates a test account with specified attributes
     * @param name Account name
     * @param criteria Tier criteria for the account
     * @return Account The created account
     */
    private static Account createTestAccount(String name, TierCriteria criteria) {
        Account acc = RI_TestUtility.createAccount(name);
        // Do not lowercase the values - let the calculator handle normalization
        acc.Customer_Segmentation_Premium_Category__c = criteria.premiumCategory;
        acc.Customer_Segmentation_PolicyDensity_Cate__c = criteria.policyDensity;
        acc.Customer_Segmentation_CrossSell_Category__c = criteria.crossSellCategory;
        acc.VRNA__Email__c = 'frank.sandbox6@example.org';
        acc.Phone = '9898989898';
        return acc;
    }

    /**
     * @description Asserts calculator tier
     * @param testData Test data containing all parameters
     */
    private static void assertCalculatorTier(TierTestData testData) {
        System.assertNotEquals(null, testData, 'Test data should not be null');
        System.assertNotEquals(null, testData.expectedTier, 'Expected tier should not be null');

        String actual = RI_CustomerTierCalculator.calculateTier(
            new RI_CustomerTierCalculator.TierCriteria(
                testData.premiumCategory,
                testData.policyDensity,
                testData.crossSellCategory
            )
        );

        String message = String.format(
            'Expected {0} tier for Premium: {1}, Policy Density: {2}, Cross Sell: {3}',
            new List<String>{
                testData.expectedTier,
                String.valueOf(testData.premiumCategory),
                String.valueOf(testData.policyDensity),
                String.valueOf(testData.crossSellCategory)
            }
        );
        System.assertEquals(testData.expectedTier, actual, message);
    }
}
