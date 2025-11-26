/**
 * @description Service class for calculating Lead Bank Pipeline counts
 * @author Renegade AI
 * @group Lead Bank
 */
public without sharing class RI_LeadBankPipelineCountService {
    /**
     * @description Calculates pipeline counts for admin users
     * @param baseWhere Base WHERE clause
     * @return Map<String, Integer> Map with total, assigned, and unassigned counts
     */
    public static Map<String, Integer> calculateAdminCounts(String baseWhere) {
        Map<String, Integer> counts = new Map<String, Integer>{
            'total' => 0,
            'assigned' => 0,
            'unassigned' => 0
        };

        counts.put('total', RI_LeadBankPipelineQueryService.executeAdminCountQuery(baseWhere, null));
        counts.put(
            'assigned',
            RI_LeadBankPipelineQueryService.executeAdminCountQuery(baseWhere, 'Lead_Assigned_To__c != null')
        );
        counts.put(
            'unassigned',
            RI_LeadBankPipelineQueryService.executeAdminCountQuery(baseWhere, 'Lead_Assigned_To__c = null')
        );

        return counts;
    }

    /**
     * @description Calculates pipeline counts for regular users
     * @param baseWhere Base WHERE clause
     * @param userId Current user ID
     * @return Map<String, Integer> Map with assigned, claimed, and total counts
     */
    public static Map<String, Integer> calculateUserCounts(String baseWhere, Id userId) {
        Map<String, Integer> counts = new Map<String, Integer>{
            'assigned' => 0,
            'claimed' => 0,
            'total' => 0
        };

        // Assigned: leads where user is owner OR assigned to user
        List<String> assignedConditions = new List<String>{
            '(OwnerId = :userId OR Lead_Assigned_To__c = :userId)'
        };
        
        // Claimed: leads where user is both owner AND assigned to user
        List<String> claimedConditions = new List<String>{
            'Lead_Assigned_To__c = :userId',
            'OwnerId = :userId'
        };

        counts.put('assigned', RI_LeadBankPipelineQueryService.executeUserCountQuery(baseWhere, userId, assignedConditions));
        counts.put('claimed', RI_LeadBankPipelineQueryService.executeUserCountQuery(baseWhere, userId, claimedConditions));
        counts.put('total', counts.get('assigned') + counts.get('claimed'));

        return counts;
    }
}