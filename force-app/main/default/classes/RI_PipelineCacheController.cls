/**
 * @description       : Generic controller for managing pipeline filters using Platform Cache
 * @author            : Development Team
 * @group             : Pipeline Filters
 * @last modified on  : 01-08-2025
 * @last modified by  : Development Team
 */
public with sharing class RI_PipelineCacheController {
    // Constants
    private static final String CACHE_PARTITION_NAME = 'pipelines';
    private static final Integer CACHE_TTL = 172800; // 48 hours in seconds

    /**
     * @description Saves user filters to Platform Cache with dynamic cache key
     * @param userId - The user ID
     * @param filterData - The filter data as JSON string
     * @param pipelineName - The name of the pipeline
     * @return Map<String, Object> - Result of the operation
     */
    @AuraEnabled(cacheable=false)
    public static Map<String, Object> saveUserFilters(String userId, String filterData, String pipelineName) {
        try {
            // Validate inputs
            if (String.isBlank(userId)) {
                return createErrorResponse('User ID is required');
            }

            if (String.isBlank(filterData)) {
                return createErrorResponse('Filter data is required');
            }

            if (String.isBlank(pipelineName)) {
                return createErrorResponse('Pipeline name is required');
            }

            // Construct partition name dynamically
            String partitionName = 'local.' + CACHE_PARTITION_NAME;

            String cacheKey = pipelineName + userId;

            // Get the cache partition
            Cache.OrgPartition partition = Cache.Org.getPartition(partitionName);

            // Store in Platform Cache partition using userId as key
            partition.put(cacheKey, filterData, CACHE_TTL);

            return createSuccessResponse(
                'Filters saved successfully',
                new Map<String, Object>{
                    'method' => 'platformCache',
                    'partition' => partitionName,
                    'pipeline' => pipelineName,
                    'cacheKey' => cacheKey,
                    'expiresAt' => DateTime.now().addSeconds(CACHE_TTL),
                    'filterSize' => filterData.length()
                }
            );
        } catch (Exception e) {
            return createErrorResponse('Failed to save filters: ' + e.getMessage());
        }
    }

    /**
     * @description Loads user filters from Platform Cache for a specific pipeline
     * @param userId - The user ID for filter retrieval
     * @param pipelineName - Name of the pipeline
     * @return Map<String, Object> - Result with filter data or error
     */
    @AuraEnabled(cacheable=false)
    public static Map<String, Object> loadUserFilters(String userId, String pipelineName) {
        try {
            // Construct partition name dynamically
            String partitionName = 'local.' + CACHE_PARTITION_NAME;

            // Get the cache partition
            Cache.OrgPartition partition = Cache.Org.getPartition(partitionName);

            // Check if the key exists in the partition
            String cacheKey = pipelineName + userId;
            if (partition.contains(cacheKey)) {
                // Retrieve from Platform Cache partition
                Object cachedData = partition.get(cacheKey);

                return createSuccessResponse(
                    'Filters loaded successfully',
                    new Map<String, Object>{
                        'method' => 'platformCache',
                        'partition' => partitionName,
                        'pipeline' => pipelineName,
                        'cacheKey' => cacheKey,
                        'data' => cachedData,
                        'dataSize' => String.valueOf(cachedData).length()
                    }
                );
            }

            return createErrorResponse('No cached filters found for pipeline: ' + pipelineName + ', user: ' + userId);
        } catch (Exception e) {
            return createErrorResponse('Failed to load filters: ' + e.getMessage());
        }
    }

    /**
     * @description Clears user filters from Platform Cache for a specific pipeline
     * @param userId - The user ID for filter removal
     * @param pipelineName - Name of the pipeline
     * @return Map<String, Object> - Result of the clear operation
     */
    @AuraEnabled(cacheable=false)
    public static Map<String, Object> clearUserFilters(String userId, String pipelineName) {
        try {
            // Construct partition name dynamically
            String partitionName = 'local.' + CACHE_PARTITION_NAME;

            // Get the cache partition
            Cache.OrgPartition partition = Cache.Org.getPartition(partitionName);

            // Remove from Platform Cache partition
            String cacheKey = pipelineName + userId;
            partition.remove(cacheKey);

            return createSuccessResponse(
                'Filters cleared successfully',
                new Map<String, Object>{
                    'method' => 'platformCache',
                    'partition' => partitionName,
                    'pipeline' => pipelineName,
                    'cacheKey' => cacheKey
                }
            );
        } catch (Exception e) {
            return createErrorResponse('Failed to clear filters: ' + e.getMessage());
        }
    }

    /**
     * @description Gets cache statistics for monitoring a specific pipeline
     * @param pipelineName - Name of the pipeline to get stats for
     * @return Map<String, Object> - Cache statistics
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getCacheStats(String pipelineName) {
        try {
            // Construct partition name dynamically
            String partitionName = 'local.' + CACHE_PARTITION_NAME;

            // Get cache partition info
            Cache.OrgPartition partition = Cache.Org.getPartition(partitionName);

            Map<String, Object> stats = new Map<String, Object>{
                'partitionName' => partitionName,
                'totalCapacity' => partition.getCapacity(),
                'maxGetTime' => partition.getMaxGetTime(),
                'cacheTTL' => CACHE_TTL,
                'pipeline' => pipelineName
            };

            return createSuccessResponse('Cache statistics retrieved', stats);
        } catch (Exception e) {
            return createErrorResponse('Failed to get cache statistics: ' + e.getMessage());
        }
    }

    /**
     * @description Bulk clear filters for multiple users in a specific pipeline
     * @param userIds - List of user IDs to clear
     * @param pipelineName - Name of the pipeline
     * @return Map<String, Object> - Result of bulk clear operation
     */
    @AuraEnabled(cacheable=false)
    public static Map<String, Object> bulkClearUserFilters(List<String> userIds, String pipelineName) {
        try {
            // Construct partition name dynamically
            String partitionName = 'local.' + CACHE_PARTITION_NAME;

            // Get the cache partition
            Cache.OrgPartition partition = Cache.Org.getPartition(partitionName);

            List<String> clearedKeys = new List<String>();
            List<String> failedKeys = new List<String>();

            for (String userId : userIds) {
                try {
                    String cacheKey = pipelineName + userId;
                    partition.remove(cacheKey);
                    clearedKeys.add(userId);
                } catch (Exception e) {
                    failedKeys.add(userId);
                }
            }

            Map<String, Object> result = new Map<String, Object>{
                'totalRequested' => userIds.size(),
                'successfullyCleared' => clearedKeys.size(),
                'failedToClear' => failedKeys.size(),
                'clearedKeys' => clearedKeys,
                'failedKeys' => failedKeys,
                'partition' => partitionName,
                'pipeline' => pipelineName
            };

            return createSuccessResponse('Bulk clear operation completed', result);
        } catch (Exception e) {
            return createErrorResponse('Failed to perform bulk clear: ' + e.getMessage());
        }
    }

    /**
     * @description Creates a standardized success response
     * @param message - Success message
     * @param data - Additional data to include
     * @return Map<String, Object> - Success response
     */
    private static Map<String, Object> createSuccessResponse(String message, Map<String, Object> data) {
        Map<String, Object> response = new Map<String, Object>{
            'success' => true,
            'message' => message,
            'timestamp' => DateTime.now()
        };

        if (data != null) {
            response.putAll(data);
        }

        return response;
    }

    /**
     * @description Creates a standardized error response
     * @param message - Error message
     * @return Map<String, Object> - Error response
     */
    private static Map<String, Object> createErrorResponse(String message) {
        return new Map<String, Object>{ 'success' => false, 'message' => message, 'timestamp' => DateTime.now() };
    }
}
