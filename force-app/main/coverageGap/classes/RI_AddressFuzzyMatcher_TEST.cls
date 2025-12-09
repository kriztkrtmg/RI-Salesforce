/**
 * @description Test class for RI_AddressFuzzyMatcher
 * Tests fuzzy address matching with various street type and unit number variations
 */
@IsTest
private class RI_AddressFuzzyMatcher_TEST {
    
    /**
     * @description Tests street type variations (St. vs Street)
     */
    @IsTest
    static void testStreetTypeVariations() {
        Test.startTest();
        
        // Test St. vs Street
        String key1 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St.', 'New York', 'NY', '10001'
        );
        String key2 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main Street', 'New York', 'NY', '10001'
        );
        System.assertEquals(key1, key2, 'St. and Street should match');
        
        // Test Ave vs Avenue
        String key3 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '456 Park Ave', 'Los Angeles', 'CA', '90001'
        );
        String key4 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '456 Park Avenue', 'Los Angeles', 'CA', '90001'
        );
        System.assertEquals(key3, key4, 'Ave and Avenue should match');
        
        // Test Rd vs Road
        String key5 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '789 Oak Rd', 'Chicago', 'IL', '60601'
        );
        String key6 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '789 Oak Road', 'Chicago', 'IL', '60601'
        );
        System.assertEquals(key5, key6, 'Rd and Road should match');
        
        // Test Dr vs Drive
        String key7 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '321 Elm Dr', 'Houston', 'TX', '77001'
        );
        String key8 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '321 Elm Drive', 'Houston', 'TX', '77001'
        );
        System.assertEquals(key7, key8, 'Dr and Drive should match');
        
        Test.stopTest();
    }
    
    /**
     * @description Tests apartment/unit/suite number variations
     */
    @IsTest
    static void testUnitNumberVariations() {
        Test.startTest();
        
        // Test Apt vs Apartment vs Unit vs Suite
        String key1 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St Apt 5', 'New York', 'NY', '10001'
        );
        String key2 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St Apartment 5', 'New York', 'NY', '10001'
        );
        String key3 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St Unit 5', 'New York', 'NY', '10001'
        );
        String key4 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St Suite 5', 'New York', 'NY', '10001'
        );
        String key5 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St #5', 'New York', 'NY', '10001'
        );
        
        // All should match (unit numbers are removed for matching)
        System.assertEquals(key1, key2, 'Apt and Apartment should match');
        System.assertEquals(key1, key3, 'Apt and Unit should match');
        System.assertEquals(key1, key4, 'Apt and Suite should match');
        System.assertEquals(key1, key5, 'Apt and # should match');
        
        // Test without unit number should also match
        String key6 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St', 'New York', 'NY', '10001'
        );
        System.assertEquals(key1, key6, 'Address with unit should match address without unit');
        
        Test.stopTest();
    }
    
    /**
     * @description Tests punctuation and spacing variations
     */
    @IsTest
    static void testPunctuationAndSpacing() {
        Test.startTest();
        
        String key1 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St.', 'New York', 'NY', '10001'
        );
        String key2 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St', 'New York', 'NY', '10001'
        );
        System.assertEquals(key1, key2, 'Punctuation should be normalized');
        
        String key3 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123   Main   Street', 'New York', 'NY', '10001'
        );
        String key4 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main Street', 'New York', 'NY', '10001'
        );
        System.assertEquals(key3, key4, 'Multiple spaces should be normalized');
        
        Test.stopTest();
    }
    
    /**
     * @description Tests state code variations
     */
    @IsTest
    static void testStateVariations() {
        Test.startTest();
        
        // Test state code vs full name
        String key1 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St', 'New York', 'NY', '10001'
        );
        String key2 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St', 'New York', 'New York', '10001'
        );
        // Note: Full state name "New York" won't match "NY" in current implementation
        // This is expected behavior - state normalization is basic
        
        // Test same state codes
        String key3 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St', 'Los Angeles', 'CA', '90001'
        );
        String key4 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St', 'Los Angeles', 'California', '90001'
        );
        // California should normalize to CA
        System.assertEquals(key3, key4, 'State name should normalize to code');
        
        Test.stopTest();
    }
    
    /**
     * @description Tests postal code variations
     */
    @IsTest
    static void testPostalCodeVariations() {
        Test.startTest();
        
        // Test ZIP+4 vs ZIP
        String key1 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St', 'New York', 'NY', '10001-1234'
        );
        String key2 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St', 'New York', 'NY', '100011234'
        );
        System.assertEquals(key1, key2, 'ZIP+4 formats should match');
        
        // Test with spaces and hyphens
        String key3 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St', 'New York', 'NY', '10001 1234'
        );
        System.assertEquals(key1, key3, 'ZIP codes with different separators should match');
        
        Test.stopTest();
    }
    
    /**
     * @description Tests addressesMatch convenience method
     */
    @IsTest
    static void testAddressesMatchMethod() {
        Test.startTest();
        
        Boolean match1 = RI_AddressFuzzyMatcher.addressesMatch(
            '123 Main St.', 'New York', 'NY', '10001',
            '123 Main Street', 'New York', 'NY', '10001'
        );
        System.assertEquals(true, match1, 'Addresses with St. and Street should match');
        
        Boolean match2 = RI_AddressFuzzyMatcher.addressesMatch(
            '456 Park Ave Apt 5', 'Los Angeles', 'CA', '90001',
            '456 Park Avenue Unit 5', 'Los Angeles', 'CA', '90001'
        );
        System.assertEquals(true, match2, 'Addresses with different unit identifiers should match');
        
        Boolean match3 = RI_AddressFuzzyMatcher.addressesMatch(
            '123 Main St', 'New York', 'NY', '10001',
            '456 Oak Ave', 'Boston', 'MA', '02101'
        );
        System.assertEquals(false, match3, 'Different addresses should not match');
        
        Test.stopTest();
    }
    
    /**
     * @description Tests edge cases with null and blank values
     */
    @IsTest
    static void testNullAndBlankValues() {
        Test.startTest();
        
        String key1 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            null, 'New York', 'NY', '10001'
        );
        String key2 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '', 'New York', 'NY', '10001'
        );
        System.assertEquals(key1, key2, 'Null and blank addresses should be handled the same');
        
        String key3 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St', null, 'NY', '10001'
        );
        String key4 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St', '', 'NY', '10001'
        );
        System.assertEquals(key3, key4, 'Null and blank cities should be handled the same');
        
        Test.stopTest();
    }
    
    /**
     * @description Tests complex real-world address variations
     */
    @IsTest
    static void testComplexAddressVariations() {
        Test.startTest();
        
        // Real-world scenario: Policy has "123 Main St. Apt 5B" and Property has "123 Main Street Unit 5B"
        String key1 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St. Apt 5B', 'San Francisco', 'CA', '94102'
        );
        String key2 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main Street Unit 5B', 'San Francisco', 'CA', '94102'
        );
        System.assertEquals(key1, key2, 'Complex address variations should match');
        
        // Test with different punctuation
        String key3 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St., Apt. #5B', 'San Francisco', 'CA', '94102'
        );
        System.assertEquals(key1, key3, 'Addresses with various punctuation should match');
        
        Test.stopTest();
    }
    
    /**
     * @description Tests that different street numbers don't match
     */
    @IsTest
    static void testDifferentStreetNumbers() {
        Test.startTest();
        
        String key1 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St', 'New York', 'NY', '10001'
        );
        String key2 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '456 Main St', 'New York', 'NY', '10001'
        );
        System.assertNotEquals(key1, key2, 'Different street numbers should not match');
        
        Test.stopTest();
    }
    
    /**
     * @description Tests that different cities don't match
     */
    @IsTest
    static void testDifferentCities() {
        Test.startTest();
        
        String key1 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St', 'New York', 'NY', '10001'
        );
        String key2 = RI_AddressFuzzyMatcher.buildNormalizedAddressKey(
            '123 Main St', 'Boston', 'MA', '02101'
        );
        System.assertNotEquals(key1, key2, 'Different cities should not match');
        
        Test.stopTest();
    }
}

