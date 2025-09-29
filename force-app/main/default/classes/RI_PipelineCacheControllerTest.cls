/**
 * @description       : Test class for RI_PipelineCacheController
 * @author            : Kishan
 * @group             : Pipeline Filters
 * @last modified on  : 02-09-2025
 * @last modified by  : Kishan
 */
@isTest
private class RI_PipelineCacheControllerTest {
    // Test data constants
    private static final String TEST_USER_ID = '005TestUser123456789';
    private static final String TEST_USER_ID_2 = '005TestUser987654321';
    private static final String TEST_USER_ID_3 = '005TestUser456789123';
    private static final String VALID_FILTER_DATA = '{"billingCompanyFilter":[],"houseFilter":false,"lobFilter":["Auto","Home"],"expirationDateFromFilter":"2025-01-01","expirationDateToFilter":"2025-12-31"}';
    private static final String COMPLEX_FILTER_DATA = '{"billingCompanyFilter":[{"id":"001","name":"Test Company"}],"primaryProducerFilter":[{"id":"005","name":"Test Producer"}],"accountManagerFilter":[{"id":"006","name":"Test Manager"}],"houseFilter":true,"lobFilter":["Auto","Home","Life"],"expirationDateFromFilter":"2025-01-01","expirationDateToFilter":"2025-12-31","quickFilters":{"Tag":["Not Started","In Progress"]}}';
    private static final String PIPELINE_NAME = 'CancellationPipeline';

    /**
     * @description Helper method to check if Platform Cache is available
     * @return Boolean indicating if Platform Cache is available
     */
    private static Boolean isPlatformCacheAvailable() {
        try {
            // Try to get the pipelines partition to see if Platform Cache is available
            Cache.Org.getPartition('local.pipelines');
            return true;
        } catch (Exception e) {
            // Platform Cache is not available
            return false;
        }
    }

    // ========================================
    // SAVE USER FILTERS TESTS
    // ========================================

    @isTest
    static void testSaveUserFiltersSuccess() {
        // Skip test if Platform Cache is not available
        if (!isPlatformCacheAvailable()) {
            return;
        }

        // Arrange
        String testUserId = TEST_USER_ID;
        String testFilterData = VALID_FILTER_DATA;

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.saveUserFilters(
            testUserId,
            testFilterData,
            PIPELINE_NAME
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.get('success'), 'Operation should be successful');
        System.assertEquals('Filters saved successfully', result.get('message'), 'Message should match');
        System.assertEquals('platformCache', result.get('method'), 'Method should be platformCache');
        System.assertEquals('local.pipelines', result.get('partition'), 'Partition should be local.pipelines');
        System.assertEquals(PIPELINE_NAME, result.get('pipeline'), 'Pipeline should match');
        System.assertEquals(
            PIPELINE_NAME + testUserId,
            result.get('cacheKey'),
            'Cache key should be pipelineName + userId'
        );
        System.assertNotEquals(null, result.get('expiresAt'), 'Expiration should be present');
        System.assertEquals(testFilterData.length(), result.get('filterSize'), 'Filter size should match');
    }

    @isTest
    static void testSaveUserFiltersEmptyUserId() {
        // Arrange
        String testUserId = '';
        String testFilterData = VALID_FILTER_DATA;

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.saveUserFilters(
            testUserId,
            testFilterData,
            PIPELINE_NAME
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(false, result.get('success'), 'Operation should fail');
        System.assertEquals('User ID is required', result.get('message'), 'Error message should match');
    }

    @isTest
    static void testSaveUserFiltersEmptyFilterData() {
        // Arrange
        String testUserId = TEST_USER_ID;
        String testFilterData = '';

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.saveUserFilters(
            testUserId,
            testFilterData,
            PIPELINE_NAME
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(false, result.get('success'), 'Operation should fail');
        System.assertEquals('Filter data is required', result.get('message'), 'Error message should match');
    }

    @isTest
    static void testSaveUserFiltersEmptyPipelineName() {
        // Arrange
        String testUserId = TEST_USER_ID;
        String testFilterData = VALID_FILTER_DATA;
        String pipelineName = '';

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.saveUserFilters(
            testUserId,
            testFilterData,
            pipelineName
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(false, result.get('success'), 'Operation should fail');
        System.assertEquals('Pipeline name is required', result.get('message'), 'Error message should match');
    }

    // ========================================
    // LOAD USER FILTERS TESTS
    // ========================================

    @isTest
    static void testLoadUserFiltersSuccess() {
        // Skip test if Platform Cache is not available
        if (!isPlatformCacheAvailable()) {
            return;
        }

        // Arrange
        String testUserId = TEST_USER_ID;
        String testFilterData = VALID_FILTER_DATA;

        // First save the filters
        RI_PipelineCacheController.saveUserFilters(testUserId, testFilterData, PIPELINE_NAME);

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.loadUserFilters(testUserId, PIPELINE_NAME);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.get('success'), 'Operation should be successful');
        System.assertEquals('Filters loaded successfully', result.get('message'), 'Message should match');
        System.assertEquals('platformCache', result.get('method'), 'Method should be platformCache');
        System.assertEquals('local.pipelines', result.get('partition'), 'Partition should be local.pipelines');
        System.assertEquals(PIPELINE_NAME, result.get('pipeline'), 'Pipeline should match');
        System.assertEquals(testFilterData, result.get('data'), 'Filter data should match');
        System.assertEquals(testFilterData.length(), result.get('dataSize'), 'Data size should match');
    }

    @isTest
    static void testLoadUserFiltersNoFilters() {
        // Skip test if Platform Cache is not available
        if (!isPlatformCacheAvailable()) {
            return;
        }

        // Arrange
        String testUserId = TEST_USER_ID_3;

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.loadUserFilters(testUserId, PIPELINE_NAME);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(false, result.get('success'), 'Operation should fail');
        System.assert(
            result.get('message').toString().contains('No cached filters found'),
            'Error message should indicate no filters found'
        );
    }

    @isTest
    static void testLoadUserFiltersEmptyUserId() {
        // Skip test if Platform Cache is not available
        if (!isPlatformCacheAvailable()) {
            return;
        }

        // Arrange
        String testUserId = '';

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.loadUserFilters(testUserId, PIPELINE_NAME);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(false, result.get('success'), 'Operation should fail');
        System.assert(
            result.get('message').toString().contains('No cached filters found'),
            'Error message should indicate no filters found'
        );
    }

    @isTest
    static void testLoadUserFiltersEmptyPipelineName() {
        // Skip test if Platform Cache is not available
        if (!isPlatformCacheAvailable()) {
            return;
        }

        // Arrange
        String testUserId = TEST_USER_ID;
        String pipelineName = '';

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.loadUserFilters(testUserId, pipelineName);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(false, result.get('success'), 'Operation should fail');
        System.assert(
            result.get('message').toString().contains('No cached filters found'),
            'Error message should indicate no filters found'
        );
    }

    // ========================================
    // CLEAR USER FILTERS TESTS
    // ========================================

    @isTest
    static void testClearUserFiltersSuccess() {
        // Skip test if Platform Cache is not available
        if (!isPlatformCacheAvailable()) {
            return;
        }

        // Arrange
        String testUserId = TEST_USER_ID;
        String testFilterData = VALID_FILTER_DATA;

        // First save the filters
        RI_PipelineCacheController.saveUserFilters(testUserId, testFilterData, PIPELINE_NAME);

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.clearUserFilters(testUserId, PIPELINE_NAME);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.get('success'), 'Operation should be successful');
        System.assertEquals('Filters cleared successfully', result.get('message'), 'Message should match');
        System.assertEquals('platformCache', result.get('method'), 'Method should be platformCache');
        System.assertEquals('local.pipelines', result.get('partition'), 'Partition should be local.pipelines');
        System.assertEquals(PIPELINE_NAME, result.get('pipeline'), 'Pipeline should match');
    }

    @isTest
    static void testClearUserFiltersEmptyUserId() {
        // Skip test if Platform Cache is not available
        if (!isPlatformCacheAvailable()) {
            return;
        }

        // Arrange
        String testUserId = '';

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.clearUserFilters(testUserId, PIPELINE_NAME);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.get('success'), 'Operation should succeed even with empty userId');
        System.assertEquals('Filters cleared successfully', result.get('message'), 'Message should match');
    }

    @isTest
    static void testClearUserFiltersEmptyPipelineName() {
        // Skip test if Platform Cache is not available
        if (!isPlatformCacheAvailable()) {
            return;
        }

        // Arrange
        String testUserId = TEST_USER_ID;
        String pipelineName = '';

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.clearUserFilters(testUserId, pipelineName);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.get('success'), 'Operation should succeed even with empty pipeline name');
        System.assertEquals('Filters cleared successfully', result.get('message'), 'Message should match');
    }

    // ========================================
    // GET CACHE STATS TESTS
    // ========================================

    @isTest
    static void testGetCacheStats() {
        // Skip test if Platform Cache is not available
        if (!isPlatformCacheAvailable()) {
            return;
        }

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.getCacheStats(PIPELINE_NAME);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.get('success'), 'Operation should be successful');
        System.assertEquals('Cache statistics retrieved', result.get('message'), 'Message should match');
        System.assertEquals('local.pipelines', result.get('partitionName'), 'Partition name should be local.pipelines');
        System.assertNotEquals(null, result.get('totalCapacity'), 'Total capacity should be present');
        System.assertNotEquals(null, result.get('maxGetTime'), 'Max get time should be present');
        System.assertEquals(172800, result.get('cacheTTL'), 'Cache TTL should match constant (48 hours)');
        System.assertEquals(PIPELINE_NAME, result.get('pipeline'), 'Pipeline should match');
    }

    @isTest
    static void testGetCacheStatsEmptyPipelineName() {
        // Skip test if Platform Cache is not available
        if (!isPlatformCacheAvailable()) {
            return;
        }

        // Arrange
        String pipelineName = '';

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.getCacheStats(pipelineName);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.get('success'), 'Operation should succeed even with empty pipeline name');
        System.assertEquals('Cache statistics retrieved', result.get('message'), 'Message should match');
    }

    // ========================================
    // BULK CLEAR USER FILTERS TESTS
    // ========================================

    @isTest
    static void testBulkClearUserFiltersSuccess() {
        // Skip test if Platform Cache is not available
        if (!isPlatformCacheAvailable()) {
            return;
        }

        // Arrange
        List<String> testUserIds = new List<String>{ TEST_USER_ID, TEST_USER_ID_2, TEST_USER_ID_3 };

        // Save filters for each user
        for (String userId : testUserIds) {
            RI_PipelineCacheController.saveUserFilters(userId, VALID_FILTER_DATA, PIPELINE_NAME);
        }

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.bulkClearUserFilters(testUserIds, PIPELINE_NAME);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.get('success'), 'Operation should be successful');
        System.assertEquals('Bulk clear operation completed', result.get('message'), 'Message should match');
        System.assertEquals(3, result.get('totalRequested'), 'Total requested should be 3');
        System.assertEquals(3, result.get('successfullyCleared'), 'Successfully cleared should be 3');
        System.assertEquals(0, result.get('failedToClear'), 'Failed to clear should be 0');
        System.assertEquals(PIPELINE_NAME, result.get('pipeline'), 'Pipeline should match');
        System.assertEquals('local.pipelines', result.get('partition'), 'Partition should be local.pipelines');
    }

    @isTest
    static void testBulkClearUserFiltersEmptyUserIds() {
        // Skip test if Platform Cache is not available
        if (!isPlatformCacheAvailable()) {
            return;
        }

        // Arrange
        List<String> testUserIds = new List<String>();

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.bulkClearUserFilters(testUserIds, PIPELINE_NAME);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.get('success'), 'Operation should succeed even with empty user IDs list');
        System.assertEquals('Bulk clear operation completed', result.get('message'), 'Message should match');
        System.assertEquals(0, result.get('totalRequested'), 'Total requested should be 0');
        System.assertEquals(0, result.get('successfullyCleared'), 'Successfully cleared should be 0');
    }

    @isTest
    static void testBulkClearUserFiltersEmptyPipelineName() {
        // Skip test if Platform Cache is not available
        if (!isPlatformCacheAvailable()) {
            return;
        }

        // Arrange
        List<String> testUserIds = new List<String>{ TEST_USER_ID };
        String pipelineName = '';

        // Act
        Test.startTest();
        Map<String, Object> result = RI_PipelineCacheController.bulkClearUserFilters(testUserIds, pipelineName);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.get('success'), 'Operation should succeed even with empty pipeline name');
        System.assertEquals('Bulk clear operation completed', result.get('message'), 'Message should match');
        System.assertEquals(1, result.get('totalRequested'), 'Total requested should be 1');
        System.assertEquals(1, result.get('successfullyCleared'), 'Successfully cleared should be 1');
    }

    // ========================================
    // DYNAMIC CACHE KEY TESTS
    // ========================================

    @isTest
    static void testDynamicCacheKeyFormat() {
        // Skip test if Platform Cache is not available
        if (!isPlatformCacheAvailable()) {
            return;
        }

        // Arrange
        String testUserId = TEST_USER_ID;
        String testFilterData = VALID_FILTER_DATA;
        String pipeline1 = 'CancellationPipeline';
        String pipeline2 = 'RenewalPipeline';

        // Act & Assert
        Test.startTest();

        // Save to different pipelines
        Map<String, Object> saveResult1 = RI_PipelineCacheController.saveUserFilters(
            testUserId,
            testFilterData,
            pipeline1
        );
        System.assertEquals(true, saveResult1.get('success'), 'Save to CancellationPipeline should be successful');
        System.assertEquals(
            pipeline1 + testUserId,
            saveResult1.get('cacheKey'),
            'Cache key should be CancellationPipeline + userId'
        );

        Map<String, Object> saveResult2 = RI_PipelineCacheController.saveUserFilters(
            testUserId,
            testFilterData,
            pipeline2
        );
        System.assertEquals(true, saveResult2.get('success'), 'Save to RenewalPipeline should be successful');
        System.assertEquals(
            pipeline2 + testUserId,
            saveResult2.get('cacheKey'),
            'Cache key should be RenewalPipeline + userId'
        );

        // Both should use the same partition
        System.assertEquals(
            'local.pipelines',
            saveResult1.get('partition'),
            'Both should use local.pipelines partition'
        );
        System.assertEquals(
            'local.pipelines',
            saveResult2.get('partition'),
            'Both should use local.pipelines partition'
        );

        // Load from both pipelines
        Map<String, Object> loadResult1 = RI_PipelineCacheController.loadUserFilters(testUserId, pipeline1);
        System.assertEquals(true, loadResult1.get('success'), 'Load from CancellationPipeline should be successful');

        Map<String, Object> loadResult2 = RI_PipelineCacheController.loadUserFilters(testUserId, pipeline2);
        System.assertEquals(true, loadResult2.get('success'), 'Load from RenewalPipeline should be successful');

        // Clear from one pipeline only
        Map<String, Object> clearResult1 = RI_PipelineCacheController.clearUserFilters(testUserId, pipeline1);
        System.assertEquals(true, clearResult1.get('success'), 'Clear from CancellationPipeline should be successful');

        // Verify isolation - CancellationPipeline cleared, RenewalPipeline still has data
        Map<String, Object> verifyResult1 = RI_PipelineCacheController.loadUserFilters(testUserId, pipeline1);
        System.assertEquals(false, verifyResult1.get('success'), 'CancellationPipeline should be cleared');

        Map<String, Object> verifyResult2 = RI_PipelineCacheController.loadUserFilters(testUserId, pipeline2);
        System.assertEquals(true, verifyResult2.get('success'), 'RenewalPipeline should still have data');

        Test.stopTest();
    }
}
