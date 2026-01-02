/**
 * @description Test class for RI_SharingResult
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_SharingResultTest {
    /**
     * @description Tests RI_SharingResult constructor initialization
     */
    @IsTest
    static void testConstructor() {
        RI_SharingResult result = new RI_SharingResult();

        System.assertEquals(0, result.successCount, 'Success count should be 0');
        System.assertEquals(0, result.failureCount, 'Failure count should be 0');
        System.assertEquals(0, result.totalCount, 'Total count should be 0');
        System.assertEquals(false, result.hasErrors, 'Should not have errors');
        System.assertEquals(null, result.errorMessage, 'ErrorMessage should be null');
    }

    /**
     * @description Tests markAsHavingErrors method
     */
    @IsTest
    static void testMarkAsHavingErrors() {
        RI_SharingResult result = new RI_SharingResult();
        result.markAsHavingErrors();

        System.assertEquals(true, result.hasErrors, 'Should have errors');
    }

    /**
     * @description Tests clearErrors method
     */
    @IsTest
    static void testClearErrors() {
        RI_SharingResult result = new RI_SharingResult();
        result.markAsHavingErrors();
        result.clearErrors();

        System.assertEquals(false, result.hasErrors, 'Should not have errors');
    }

    /**
     * @description Tests isSuccess method when there are no errors
     */
    @IsTest
    static void testIsSuccessWithNoErrors() {
        RI_SharingResult result = new RI_SharingResult();
        result.successCount = 5;
        result.totalCount = 5;

        System.assertEquals(true, result.isSuccess(), 'Should be successful');
    }

    /**
     * @description Tests isSuccess method when there are errors
     */
    @IsTest
    static void testIsSuccessWithErrors() {
        RI_SharingResult result = new RI_SharingResult();
        result.successCount = 3;
        result.failureCount = 2;
        result.totalCount = 5;
        result.markAsHavingErrors();

        System.assertEquals(false, result.isSuccess(), 'Should not be successful');
    }

    /**
     * @description Tests isSuccess method when there are failures
     */
    @IsTest
    static void testIsSuccessWithFailures() {
        RI_SharingResult result = new RI_SharingResult();
        result.successCount = 3;
        result.failureCount = 2;
        result.totalCount = 5;

        System.assertEquals(false, result.isSuccess(), 'Should not be successful when there are failures');
    }

    /**
     * @description Tests setter methods for result properties
     */
    @IsTest
    static void testSetters() {
        RI_SharingResult result = new RI_SharingResult();
        result.successCount = 10;
        result.failureCount = 2;
        result.totalCount = 12;
        result.errorMessage = 'Test error';

        System.assertEquals(10, result.successCount, 'Success count should be set');
        System.assertEquals(2, result.failureCount, 'Failure count should be set');
        System.assertEquals(12, result.totalCount, 'Total count should be set');
        System.assertEquals('Test error', result.errorMessage, 'Error message should be set');
    }
}
