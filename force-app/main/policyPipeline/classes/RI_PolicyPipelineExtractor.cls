/**
 * @description       : Main entry point for Policy Pipeline data extraction
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 06-18-2025
 * @last modified by  : Sankalpa KC
 **/
public without sharing class RI_PolicyPipelineExtractor {
    /**
     * @description Retrieves paginated policy pipeline data with optional tag filtering and search functionality
     * @param params RI_PolicyPipelineExtractorDto DTO containing all filtering and pagination parameters
     * @return List<VRNA__Policy__c> List of filtered and ordered policies
     */
    @AuraEnabled
    public static List<VRNA__Policy__c> getPolicyPipelineData(RI_PolicyPipelineExtractorDto params) {
        try {
            return RI_PolicyPipelineQueryService.queryPolicies(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error loading policies: ' + e.getMessage());
        }
    }

    /**
     * @description Gets total count of policies matching filter criteria
     * @param params RI_PolicyPipelineCountDto DTO containing all filtering parameters
     * @return Integer Total count of matching policies
     */
    @AuraEnabled
    public static Integer getPolicyPipelineCount(RI_PolicyPipelineExtractorDto params) {
        // Count policies using service
        try {
            return RI_PolicyPipelineQueryService.countPolicies(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error counting policies: ' + e.getMessage());
        }
    }

    /**
     * @description Creates follow up tasks for the given policies
     * @param requestDto RI_FollowUpTaskDto DTO containing all follow up task details
     */
    @AuraEnabled
    public static void createFollowUp(RI_FollowUpTaskDto requestDto) {
        try {
            validateFollowUpRequest(requestDto);
            RI_PolicyPipelineBulkActionService.createFollowUpTasks(requestDto);
        } catch (Exception e) {
            throw new AuraHandledException('Error creating follow up: ' + e.getMessage());
        }
    }

    /**
     * @description Marks policies as lost
     * @param requestDto RI_MarkAsLostDto DTO containing all mark as lost details
     */
    @AuraEnabled
    public static void markAsLost(List<RI_MarkAsLostDto> requestDto) {
        try {
            RI_PolicyPipelineBulkActionService.markAsLost(requestDto);

            // CAP submission status sync: mirror SF "Lost" decision into the
            // link row for each policy so an outbound callback fires per id.
            // Non-CAP policies have no link row — swallow AuraHandledException.
            if (requestDto != null) {
                for (RI_MarkAsLostDto p : requestDto) {
                    if (p == null || String.isBlank(p.policyId)) {
                        continue;
                    }
                    try {
                        RI_SubmissionStatusSyncService.recordTransition(Id.valueOf(p.policyId), 'Lost');
                    } catch (AuraHandledException ahe) {
                        // policy isn't CAP-originated — no link row exists. Non-fatal.
                        System.debug(LoggingLevel.WARN, 'recordTransition skipped: ' + ahe.getMessage());
                    } catch (Exception ex) {
                        System.debug(LoggingLevel.ERROR, 'recordTransition failed: ' + ex.getMessage());
                    }
                }
            }
        } catch (Exception e) {
            String errorMsg = 'Error marking policies as lost: ' + e.getTypeName() + ': ' + e.getMessage();
            AuraHandledException ahe = new AuraHandledException(errorMsg);
            ahe.setMessage(errorMsg);
            throw ahe;
        }
    }

    /**
     * @description Updates the Next X-Date for a policy and optionally creates a Winback prospect
     * @param policyId The ID of the policy to update
     * @param nextXDate The next X-Date value to set
     * @param winback Whether to flag as winback and create a winback prospect policy
     */
    @AuraEnabled
    public static void updateXDate(String policyId, String nextXDate, Boolean winback) {
        try {
            RI_PolicyPipelineBulkActionService.updateXDate(policyId, nextXDate, winback);
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            String errorMsg = 'Error updating X-Date: ' + e.getMessage();
            AuraHandledException ahe = new AuraHandledException(errorMsg);
            ahe.setMessage(errorMsg);
            throw ahe;
        }
    }

    /**
     * @description Updates the follow up for the given policies
     * @param requestDto RI_UpdateFollowUpDto DTO containing all update follow up details
     */
    @AuraEnabled
    public static void updateFollowUp(List<Map<String, Object>> requestDto) {
        try {
            RI_PolicyPipelineBulkActionService.updateFollowUp(requestDto);
        } catch (Exception e) {
            throw new AuraHandledException('Error updating follow up: ' + e.getMessage());
        }
    }
    /**
     * @description Retrieves total opportunity data including counts and premium values
     * @param params RI_PolicyPipelineExtractorDto DTO containing all filtering parameters
     * @return Map<String, Object> Map containing total opportunity statistics
     */
    @AuraEnabled
    public static Map<String, Object> getTotalOpportunityData(RI_PolicyPipelineExtractorDto params) {
        try {
            return RI_PolicyPipelineQueryService.getTotalOpportunityData(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error getting total opportunity data: ' + e.getMessage());
        }
    }

    /**
     * @description Creates a log for the interaction
     * @param loggerDto The DTO containing the log details
     */
    @AuraEnabled
    public static void createLog(RI_PipelineLoggerDto loggerDto) {
        RI_PipelineLoggingService.addLog(loggerDto);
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
     * @description Validates the follow-up task request DTO
     * @param requestDto The DTO containing follow-up task details
     * @throws HandledException if validation fails
     */
    private static void validateFollowUpRequest(RI_FollowUpTaskDto requestDto) {
        Map<String, Object> validations = new Map<String, Object>{
            'Subject' => requestDto.subject,
            'Follow up date' => requestDto.followUpDate,
            'Priority' => requestDto.priority
        };

        // Validate required string fields
        for (String field : validations.keySet()) {
            if (String.isBlank((String) validations.get(field))) {
                throw new HandledException(field + ' is required');
            }
        }

        // Validate policy IDs
        if (requestDto.policyIds == null || requestDto.policyIds.isEmpty()) {
            throw new HandledException('At least one policy is required');
        }
    }
}
