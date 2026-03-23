/**
 * @description Service for Precis progress API: flow completion by CRM opportunity (policy) id.
 */
public with sharing class RI_ProgressService {
    private static final String PROGRESS_ENDPOINT = '/precis/impl/api/v1/progress';
    private static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();

    /**
     * @description Progress API response for flow completion (0-100). Maps to ProgressResponseDto.
     */
    public class ProgressInfo {
        @AuraEnabled
        public String contextObjectId;
        @AuraEnabled
        public String factTransactionId;
        /** @description Completion percentage */
        @AuraEnabled
        public Double completionPercentage;
        /** @description Total questions */
        @AuraEnabled
        public Integer totalQuestions;
        /** @description Total answered */
        @AuraEnabled
        public Long totalAnswered;
        /** @description Current header name */
        @AuraEnabled
        public String currentHeaderName;
        /** When the flow progress was first created (e.g. ISO-8601 or epoch string from API). */
        @AuraEnabled
        public String createdDate;
        /** When the flow progress was last updated. */
        @AuraEnabled
        public String lastModifiedDate;
    }

    /**
     * @description GET progress by CRM opportunity (policy) id. Returns completion % and counts for the flow.
     * @param opportunityId Policy (opportunity) Id
     * @return ProgressInfo or null if 404 / no FactTransaction for this opportunity
     */
    @AuraEnabled(cacheable=false)
    public static ProgressInfo getProgressByOpportunityId(Id opportunityId) {
        if (opportunityId == null) {
            return null;
        }
        try {
            String url =
                settings.Renegade_Base_URL__c +
                PROGRESS_ENDPOINT +
                '?opportunityId=' +
                EncodingUtil.urlEncode(String.valueOf(opportunityId), 'UTF-8');
            RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
            params.setUrlOrNamedCredential(url);
            params.setHeaderMap(
                new Map<String, Object>{ 'Accept' => 'application/json', 'Authorization' => getToken() }
            );
            params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
            String response = (String) RI_HttpCalloutUtility.doGet(params);
            if (String.isBlank(response)) {
                return null;
            }
            ProgressResponseWrapper wrapper = (ProgressResponseWrapper) JSON.deserialize(
                response,
                ProgressResponseWrapper.class
            );
            return wrapper.data;
        } catch (Exception e) {
            Logger.error('Progress API call failed: ' + e.getMessage(), e);
            return null;
        }
    }

    private static String getToken() {
        return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }

    private class ProgressResponseWrapper {
        /** @description Data */
        public ProgressInfo data;
    }
}
