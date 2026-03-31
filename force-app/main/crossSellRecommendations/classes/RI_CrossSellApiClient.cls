public with sharing class RI_CrossSellApiClient {
    private static final String NAMED_CREDENTIAL = 'callout:Hobnob_Athena';
    private static final String RECOMMENDATIONS_PATH = '/athena/api/v1/cross_sell/recommendations';

    public static RI_CrossSellDTO.RecommendationResponse getRecommendations(
        RI_CrossSellDTO.RecommendationRequest request
    ) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams()
            .setUrlOrNamedCredential(NAMED_CREDENTIAL)
            .setPath(RECOMMENDATIONS_PATH)
            .setPayload(JSON.serialize(request))
            .setHeaderMap(
                new Map<String, Object>{ 'Content-Type' => 'application/json', 'Accept' => 'application/json' }
            )
            .setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);

        String responseBody = (String) RI_HttpCalloutUtility.doPost(params);

        if (String.isBlank(responseBody)) {
            AuraHandledException ex = new AuraHandledException('Empty response from cross-sell recommendations API');
            ex.setMessage('Empty response from cross-sell recommendations API');
            throw ex;
        }

        return (RI_CrossSellDTO.RecommendationResponse) JSON.deserialize(
            responseBody,
            RI_CrossSellDTO.RecommendationResponse.class
        );
    }
}
