/**
 * @description       : Generic cache utilities for pipeline filter persistence across all pipelines
 * @author            : Kishan
 * @group             : Cache Utils
 * @last modified on  : 02-09-2025
 * @last modified by  : Kishan
**/
import Id from '@salesforce/user/Id';

/**
 * Generic cache utilities that can be used across all pipelines
 * @param {Object} apexImports - Object containing Apex method imports
 * @param {string} pipelineName - Name of the pipeline for storage keys and logging
 * @returns {Object} Configured cache utilities
 */
export const createCacheUtils = (apexImports, pipelineName) => {
    const {
        saveUserFilters,
        loadUserFilters,
        clearUserFilters,
        getCacheStats: getCacheStatsApex
    } = apexImports;

    // Filter Persistence Utilities
    const FILTER_STORAGE_KEY = `${pipelineName.toLowerCase()}_filters`;
    const FILTER_STORAGE_VERSION = '1.0';

    /**
     * Saves filters to localStorage with versioning
     * @param {Object} filters - The filters object to save
     * @param {string} userId - Current user ID for user-specific storage
     */
    const saveFiltersToStorage = (filters, userId = '') => {
        try {
            const storageKey = userId ? `${FILTER_STORAGE_KEY}_${userId}` : FILTER_STORAGE_KEY;
            const filterData = {
                version: FILTER_STORAGE_VERSION,
                timestamp: new Date().toISOString(),
                filters: filters
            };
            localStorage.setItem(storageKey, JSON.stringify(filterData));
        } catch (error) {
            console.error(`Error saving filters to localStorage for ${pipelineName}:`, error);
        }
    };

    /**
     * Loads filters from localStorage
     * @param {string} userId - Current user ID for user-specific storage
     * @returns {Object|null} The saved filters or null if not found
     */
    const loadFiltersFromStorage = (userId = '') => {
        try {
            const storageKey = userId ? `${FILTER_STORAGE_KEY}_${userId}` : FILTER_STORAGE_KEY;
            const storedData = localStorage.getItem(storageKey);
            
            if (!storedData) {
                return null;
            }

            const filterData = JSON.parse(storedData);
            
            // Check version compatibility
            if (filterData.version !== FILTER_STORAGE_VERSION) {
                localStorage.removeItem(storageKey);
                return null;
            }

            // Check if filters are older than 30 days
            const filterAge = new Date() - new Date(filterData.timestamp);
            const maxAge = 30 * 24 * 60 * 60 * 1000; // 30 days in milliseconds
            
            if (filterAge > maxAge) {
                localStorage.removeItem(storageKey);
                return null;
            }

            return filterData.filters;
        } catch (error) {
            console.error(`Error loading filters from localStorage for ${pipelineName}:`, error);
            return null;
        }
    };

    /**
     * Clears saved filters from localStorage
     * @param {string} userId - Current user ID for user-specific storage
     */
    const clearFiltersFromStorage = (userId = '') => {
        try {
            const storageKey = userId ? `${FILTER_STORAGE_KEY}_${userId}` : FILTER_STORAGE_KEY;
            localStorage.removeItem(storageKey);
        } catch (error) {
            console.error(`Error clearing filters from localStorage for ${pipelineName}:`, error);
        }
    };

    /**
     * Merges filters from multiple sources with priority
     * @param {Object} defaultFilters - Default filter values
     * @param {Object} storageFilters - Filters from localStorage
     * @returns {Object} Merged filters object
     */
    const mergeFilters = (defaultFilters, storageFilters = {}) => {
        const merged = { ...defaultFilters };
        
        // Apply storage filters first (lowest priority)
        Object.entries(storageFilters).forEach(([key, value]) => {
            if (value !== null && value !== undefined && value !== '') {
                if (Array.isArray(value) && value.length === 0) {
                    // Don't override with empty arrays
                    return;
                }
                merged[key] = value;
            }
        });
        
        return merged;
    };

    /**
     * Saves filters to Platform Cache via Apex
     * @param {Object} filters - The filters object to save
     * @param {string} userId - Current user ID
     * @returns {Promise<Object>} Result of the save operation
     */
    const saveFiltersToCache = async (filters, userId) => {
        try {
            if (!userId) {
                return { success: false, message: 'No user ID available' };
            }

            // Convert filters to JSON string
            const filterData = JSON.stringify(filters);
            
            // Call Apex method
            const result = await saveUserFilters({ userId: userId, filterData: filterData, pipelineName: pipelineName });
            
            if (result.success) {
                return result;
            } else {
                return result;
            }
            
        } catch (error) {
            console.error(`Error saving filters to Platform Cache for ${pipelineName}:`, error);
            return { success: false, message: error.message || 'Unknown error' };
        }
    };

    /**
     * Loads filters from Platform Cache via Apex
     * @param {string} userId - Current user ID
     * @returns {Promise<Object|null>} The saved filters or null if not found
     */
    const loadFiltersFromCache = async (userId) => {
        try {
            if (!userId) {
                return null;
            }

            // Call Apex method
            const result = await loadUserFilters({ userId: userId, pipelineName: pipelineName });
            
            if (result.success && result.data) {
                // Parse the filter data
                try {
                    const filters = JSON.parse(result.data);
                    return filters;
                } catch (parseError) {
                    console.error(`Error parsing cached filter data for ${pipelineName}:`, parseError);
                    return null;
                }
            } else {
                return null;
            }
            
        } catch (error) {
            console.error(`Error loading filters from Platform Cache for ${pipelineName}:`, error);
            return null;
        }
    };

    /**
     * Clears filters from Platform Cache via Apex
     * @param {string} userId - Current user ID
     * @returns {Promise<Object>} Result of the clear operation
     */
    const clearFiltersFromCache = async (userId) => {
        try {
            if (!userId) {
                return { success: false, message: 'No user ID available' };
            }

            // Call Apex method
            const result = await clearUserFilters({ userId: userId, pipelineName: pipelineName });
            
            if (result.success) {
                return result;
            } else {
                return result;
            }
            
        } catch (error) {
            console.error(`Error clearing filters from Platform Cache for ${pipelineName}:`, error);
            return { success: false, message: error.message || 'Unknown error' };
        }
    };

    /**
     * Gets cache statistics for monitoring
     * @returns {Promise<Object>} Cache statistics
     */
    const getCacheStats = async () => {
        try {
            // Call Apex method
            const result = await getCacheStatsApex({ pipelineName: pipelineName });
            
            if (result.success) {
                return result;
            } else {
                return result;
            }
            
        } catch (error) {
            console.error(`Error getting cache statistics for ${pipelineName}:`, error);
            return { success: false, message: error.message || 'Unknown error' };
        }
    };

    /**
     * Enhanced cross-browser filter persistence with Platform Cache priority
     * @param {Object} filters - The filters object to save
     * @param {string} userId - Current user ID
     * @returns {Promise<Object>} Result of the persistence operation
     */
    const persistFiltersCrossBrowser = async (filters, userId) => {
        try {
            // 1. Try Platform Cache first (fastest, cross-browser)
            const cacheResult = await saveFiltersToCache(filters, userId);
            
            if (cacheResult.success) {
                // Also save to localStorage as backup
                saveFiltersToStorage(filters, userId);
                
                return {
                    success: true,
                    method: 'platformCache',
                    pipeline: pipelineName,
                    message: `Filters saved across all devices and browsers for ${pipelineName}`,
                    cacheResult: cacheResult
                };
            }
            
            // 2. Fallback to localStorage (local only)
            saveFiltersToStorage(filters, userId);
            
            return {
                success: true,
                method: 'localStorage',
                pipeline: pipelineName,
                fallback: true,
                message: `Filters saved locally only for ${pipelineName} (Platform Cache unavailable)`,
                cacheError: cacheResult.message
            };
            
        } catch (error) {
            console.error(`Error in cross-browser persistence for ${pipelineName}:`, error);
            
            // 3. Final fallback to localStorage only
            try {
                saveFiltersToStorage(filters, userId);
                
                return {
                    success: true,
                    method: 'localStorage',
                    pipeline: pipelineName,
                    fallback: true,
                    error: true,
                    message: `Filters saved locally only for ${pipelineName} (error occurred)`,
                    errorDetails: error.message
                };
            } catch (localError) {
                console.error(`Even localStorage fallback failed for ${pipelineName}:`, localError);
                return {
                    success: false,
                    method: 'none',
                    pipeline: pipelineName,
                    message: `Failed to save filters to any storage method for ${pipelineName}`,
                    error: error.message,
                    localError: localError.message
                };
            }
        }
    };

    /**
     * Enhanced cross-browser filter loading with Platform Cache priority
     * @param {string} userId - Current user ID
     * @returns {Promise<Object|null>} The loaded filters or null if not found
     */
    const loadFiltersCrossBrowser = async (userId) => {
        try {
            // 1. Try Platform Cache first (cross-browser)
            const cacheResult = await loadFiltersFromCache(userId);
            
            if (cacheResult) {
                return cacheResult;
            }
            
            // 2. Fallback to localStorage
            const localFilters = loadFiltersFromStorage(userId);
            if (localFilters) {
                return localFilters;
            }
            
            return null;
            
        } catch (error) {
            console.error(`Error in cross-browser filter loading for ${pipelineName}:`, error);
            
            // Try localStorage as last resort
            try {
                const localFilters = loadFiltersFromStorage(userId);
                if (localFilters) {
                    return localFilters;
                }
            } catch (localError) {
                console.error(`Even localStorage fallback failed for ${pipelineName}:`, localError);
            }
            
            return null;
        }
    };

    /**
     * Enhanced cross-browser filter clearing
     * @param {string} userId - Current user ID
     * @returns {Promise<Object>} Result of the clear operation
     */
    const clearFiltersCrossBrowser = async (userId) => {
        try {
            const results = {
                platformCache: false,
                localStorage: false,
                errors: []
            };
            
            // 1. Clear from Platform Cache
            try {
                const cacheResult = await clearFiltersFromCache(userId);
                if (cacheResult.success) {
                    results.platformCache = true;
                } else {
                    results.errors.push(`Platform Cache: ${cacheResult.message}`);
                }
            } catch (error) {
                results.errors.push(`Platform Cache: ${error.message}`);
            }
            
            // 2. Clear from localStorage
            try {
                clearFiltersFromStorage(userId);
                results.localStorage = true;
            } catch (error) {
                results.errors.push(`localStorage: ${error.message}`);
            }
            
            const success = results.platformCache || results.localStorage;
            
            return {
                success: success,
                pipeline: pipelineName,
                message: success ? `Filters cleared successfully for ${pipelineName}` : `Failed to clear filters from all sources for ${pipelineName}`,
                results: results
            };
            
        } catch (error) {
            console.error(`Error in cross-browser filter clearing for ${pipelineName}:`, error);
            return {
                success: false,
                pipeline: pipelineName,
                message: `Error occurred during filter clearing for ${pipelineName}`,
                error: error.message
            };
        }
    };

    // Return the configured cache utilities
    return {
        // Constants
        FILTER_STORAGE_KEY,
        FILTER_STORAGE_VERSION,
        
        // Core functions
        saveFiltersToStorage,
        loadFiltersFromStorage,
        clearFiltersFromStorage,
        mergeFilters,
        
        // Platform Cache functions
        saveFiltersToCache,
        loadFiltersFromCache,
        clearFiltersFromCache,
        
        // Cross-browser functions
        persistFiltersCrossBrowser,
        loadFiltersCrossBrowser,
        clearFiltersCrossBrowser,
        
        // Monitoring functions
        getCacheStats
    };
};

/**
 * Gets the current user ID from the page context
 * @returns {string} Current user ID or empty string
 */
export const getCurrentUserId = () => {
    return Id;
};
