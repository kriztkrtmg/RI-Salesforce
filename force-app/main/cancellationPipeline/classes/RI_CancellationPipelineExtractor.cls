/**
 * @description       : Main entry point for Cancellation Pipeline data extraction
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 08-05-2025
 * @last modified by  : Sumee
 **/

public without sharing class RI_CancellationPipelineExtractor {
    /**
     * @description Retrieves paginated cancellation pipeline data with optional tag filtering and search functionality
     * @param params RI_CancellationPipelineExtractorDto DTO containing all filtering and pagination parameters
     * @return List<VRNA__Policy__c> List of filtered and ordered policies
     */

    @AuraEnabled
    public static List<VRNA__Policy__c> getCancellationPipelineData(RI_CancellationPipelineExtractorDto params) {
        try {
            return RI_CancellationPipelineQueryService.queryPolicies(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error loading policies: ' + e.getMessage());
        }
    }

    /**
     * @description Gets total count of policies matching filter criteria
     * @param params RI_CancellationPipelineExtractorDto DTO containing all filtering parameters
     * @return Integer Total count of matching policies
     */

    @AuraEnabled
    public static Integer getCancellationPipelineCount(RI_CancellationPipelineExtractorDto params) {
        // Count policies using service
        try {
            return RI_CancellationPipelineQueryService.countPolicies(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error counting policies: ' + e.getMessage());
        }
    }

    /**
     * @description Gets cancellation pipeline counter data for the counter bar
     * @param params RI_CancellationPipelineExtractorDto DTO containing filtering parameters (optional)
     * @return Map<String, Object> Counter data including saved percentage, policy counts, and premium totals
     */

    @AuraEnabled
    public static Map<String, Object> getCancellationPipelineCounterData(RI_CancellationPipelineExtractorDto params) {
        try {
            return RI_CancellationPipelineQueryService.getCancellationPipelineCounterData(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error loading counter data: ' + e.getMessage());
        }
    }

    /**
     * @description Sends portal link emails to insured contacts for selected policies
     * @param policyIds List of policy IDs to send portal links for
     * @return RI_BulkActionResult Result object containing success/failure details for each policy
     */
    @AuraEnabled
    public static RI_BulkActionResult sendPortalLinks(List<String> policyIds) {
        try {
            return RI_PolicyPipelineBulkActionService.sendPortalLinks(policyIds);
        } catch (Exception e) {
            throw new AuraHandledException('Error sending portal links: ' + e.getMessage());
        }
    }

    /**
     * @description Gets the latest cancellation PCH (Policy Change History) for a given policy
     * Finds the most recent Change Request Endorsement where Type is 'Cancellation' and Is_Pushed is true
     * @param policyId The ID of the policy to get cancellation PCH for
     * @return Map<String, Object> Cancellation PCH details including reason, date, description, status, and affected policy type
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getLatestCancellationPCH(Id policyId) {
        try {
            if (policyId == null) {
                return new Map<String, Object>{ 'success' => false, 'message' => 'Policy ID is required' };
            }

            // Query for the latest pushed cancellation PCH
            List<VRNA__Change_Request_Endorsement__c> cancellationPCHs = [
                SELECT
                    Id,
                    Name,
                    VRNA__Type__c,
                    VRNA__Cancellation_Reason__c,
                    VRNA__Cancellation_Method__c,
                    Cancellation_Type__c,
                    VRNA__Endorsement_Effective_Date__c,
                    VRNA__Status__c,
                    VRNA__Is_Pushed__c,
                    VRNA__Premium_Amount__c,
                    VRNA__Policy__c,
                    VRNA__Policy__r.VRNA__Policy_Type__c,
                    VRNA__Policy__r.VRNA__Policy_Number__c,
                    VRNA__Policy__r.VRNA__Billing_Company__r.Name,
                    CreatedDate,
                    LastModifiedDate
                FROM VRNA__Change_Request_Endorsement__c
                WHERE VRNA__Policy__c = :policyId AND VRNA__Type__c = 'Cancellation' AND VRNA__Is_Pushed__c = TRUE
                ORDER BY VRNA__Endorsement_Effective_Date__c DESC, CreatedDate DESC
                LIMIT 1
            ];

            if (cancellationPCHs.isEmpty()) {
                return new Map<String, Object>{
                    'success' => false,
                    'message' => 'No cancellation PCH found for this policy',
                    'hasPCH' => false
                };
            }

            VRNA__Change_Request_Endorsement__c pch = cancellationPCHs[0];

            // Build response with PCH details
            Map<String, Object> result = new Map<String, Object>{
                'success' => true,
                'hasPCH' => true,
                'pchId' => pch.Id,
                'pchName' => pch.Name,
                'type' => pch.VRNA__Type__c,
                'cancellationReason' => pch.VRNA__Cancellation_Reason__c,
                'cancellationMethod' => pch.VRNA__Cancellation_Method__c,
                'cancellationType' => pch.Cancellation_Type__c,
                'endorsementEffectiveDate' => pch.VRNA__Endorsement_Effective_Date__c,
                'status' => pch.VRNA__Status__c,
                'isPushed' => pch.VRNA__Is_Pushed__c,
                'premiumAmount' => pch.VRNA__Premium_Amount__c,
                'affectedPolicyType' => pch.VRNA__Policy__r?.VRNA__Policy_Type__c,
                'policyNumber' => pch.VRNA__Policy__r?.VRNA__Policy_Number__c,
                'carrier' => pch.VRNA__Policy__r?.VRNA__Billing_Company__r?.Name,
                'createdDate' => pch.CreatedDate,
                'lastModifiedDate' => pch.LastModifiedDate
            };

            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching cancellation PCH: ' + e.getMessage());
        }
    }
}
