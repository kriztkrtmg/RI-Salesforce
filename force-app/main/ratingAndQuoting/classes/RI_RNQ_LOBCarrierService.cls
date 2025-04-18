public class RI_RNQ_LOBCarrierService {
	static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();

	/**
	 * Retrieves all the documents from md_line_of_business collection based on lineOfBusinessCode and stateCode
	 * @param lineOfBusinessCode - HOME/AUTO/FLOOD, stateCode - GA/FL/TX etc
	 * @return documents from md_line_of_business in RI_LOBCarrier format.
	 */
	public static List<RI_LOBCarrier> getLOBCarriers(String lineOfBusinessCode, String stateCode) {
		String carriersEndpoint =
			settings.Renegade_Base_URL__c +
			String.format(RI_RNQ_Config.PHOENIX_LOB_URL, new List<Object>{ lineOfBusinessCode });

		if (String.isNotBlank(stateCode)) {
			carriersEndpoint += RI_RNQ_Config.STATE_PARAMS + stateCode;
		}

		// Reused code from RI_LOBCarrierService.cls > getLOBCarriers > performGetRequest
		String response = performGetRequest(carriersEndpoint);

		List<RI_LOBCarrier> responseCarriers = (List<RI_LOBCarrier>) JSON.deserialize(
			response,
			List<RI_LOBCarrier>.class
		);

		return responseCarriers;
	}

	private static String performGetRequest(String carriersEndpoint) {
		RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
		params.setUrlOrNamedCredential(carriersEndpoint);
		params.setHeaderMap(new Map<String, Object>{ 'Content-Type' => 'application/json', 'Accept' => '*/*' });
		params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);

		String response = (String) RI_HttpCalloutUtility.doGet(params);
		return response;
	}
}
