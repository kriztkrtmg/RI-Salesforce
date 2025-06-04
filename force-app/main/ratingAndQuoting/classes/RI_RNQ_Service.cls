/**
 * @description Service class for the rating and quoting module, providing methods to retrieve LOB carriers, build quote requests, and build appointment requests.
 * @author Christopher Thokar
 * @last modified on 06-04-2025
 */
public class RI_RNQ_Service {
	private static Renegade_Org_Settings__c settings;
	
	/**
	 * @description Retrieves all the documents from md_line_of_business collection based on lineOfBusinessCode and stateCode.
	 * @param lineOfBusinessCode The line of business code (e.g., HOME, AUTO, FLOOD).
	 * @param stateCode The state code (e.g., GA, FL, TX).
	 * @return List<RI_LOBCarrier> The list of carriers in RI_LOBCarrier format.
	 */
	public static List<RI_LOBCarrier> getLOBCarriers(String lineOfBusinessCode, String stateCode) {
		String carriersEndpoint =
			getSettings().Renegade_Base_URL__c +
			String.format(RI_RNQ_Config.PHOENIX_LOB_URL, new List<Object>{ lineOfBusinessCode });

		if (String.isNotBlank(stateCode)) {
			carriersEndpoint += RI_RNQ_Config.STATE_PARAMS + stateCode;
		}

		// Reused code from RI_LOBCarrierService.cls > getLOBCarriers > performGetRequest
		String response = performGetRequest(carriersEndpoint);

		if (String.isBlank(response)) {
			return new List<RI_LOBCarrier>();
		}

		List<RI_LOBCarrier> responseCarriers = (List<RI_LOBCarrier>) JSON.deserialize(
			response,
			List<RI_LOBCarrier>.class
		);

		return responseCarriers;
	}

	/**
	 * @description Performs a GET request to the specified carriers endpoint and returns the response as a string.
	 * @param carriersEndpoint The endpoint URL to send the GET request to.
	 * @return String The response from the GET request.
	 */
	private static String performGetRequest(String carriersEndpoint) {
		RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
		params.setUrlOrNamedCredential(carriersEndpoint);
		params.setHeaderMap(new Map<String, Object>{ 'Content-Type' => 'application/json', 'Accept' => '*/*' });
		params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);

		String response = (String) RI_HttpCalloutUtility.doGet(params);
		return response;
	}

	/**
	 * @description Retrieves the Renegade Org Settings, using a cached version if available.
	 * @return Renegade_Org_Settings__c The org settings record.
	 */
	private static Renegade_Org_Settings__c getSettings() {
		if (settings == null) {
			settings = Renegade_Org_Settings__c.getOrgDefaults();
		}
		return settings;
	}

	/**
	 * @description Builds a Quote_Request__c record from the provided request data and account Id.
	 * @param requestData The quote request DTO containing input data.
	 * @param accountId The Id of the account for which to build the quote request.
	 * @return Quote_Request__c The constructed quote request record.
	 */
	public static Quote_Request__c quoteRequestRecordBuilder(RI_RNQ_QuoteRequestDto requestData, string accountId) {
		Quote_Request__c quoteRequest = new Quote_Request__c();
		quoteRequest.Policy__c = requestData.policyId;
		quoteRequest.Policy_Type__c = requestData.policyType;
		quoteRequest.Line_of_Business_Type__c = requestData.lobType;
		quoteRequest.Department__c = requestData.department;
		quoteRequest.Quoting_State__c = requestData.quotingState;
		quoteRequest.Quick_Quote__c = requestData.quickQuote;
		quoteRequest.Source__c = requestData.source;
		quoteRequest.Status__c = requestData.status;
		quoteRequest.Carrier_Codes__c = String.join(requestData.carrierCodes, ',');
		// Setting Last_Stage__c based on first header label of provide lineOfBusiness
		quoteRequest.Last_Stage__c =
			'Q&A: ' + RI_RNQ_QueryHelper.getFirstHeaderLabel(quoteRequest.Line_of_Business_Type__c);

		// Extracting Property__c asset record Id incase of HOME lob
		if (requestData.lobType == 'HOME') {
			quoteRequest.Property__c = RI_RNQ_QueryHelper.getPropertyAssetFromAccount(accountId);
		}
		return quoteRequest;
	}

	/**
	 * @description Builds a Request__c record for a carrier appointment from the provided request data.
	 * @param requestData The request object DTO containing input data.
	 * @return Request__c The constructed appointment request record.
	 */
	public static Request__c appointmentRequestRecordBuilder(RI_RNQ_RequestObjectDto requestData) {
		Id loggedInUserId = UserInfo.getUserId();
		Request__c request = new Request__c();
		request.Why_do_you_need_this_carrier__c = requestData.whyDoYouNeedThisCarrier;
		request.Type_of_target_client__c = requestData.typeOfTargetClient;
		request.Targeting_any_specific_area__c = requestData.targetingAnySpecificArea;
		request.Target_LOB__c = requestData.policyType;
		request.State_Applied_For__c = requestData.stateAppliedFor;
		request.Carrier_Name__c = requestData.carrierName;
		request.Request_Type__c = 'Carrier Appointment';
		request.Request_Subtype__c = 'Appointment';
		request.Priority__c = 'Medium';
		request.Carrier_Appointment_Status__c = 'Not Started';
		request.Creation_Source__c = 'Carrier Page';
		request.Agent_Name__c = loggedInUserId;
		request.Agent__c = RI_RNQ_QueryHelper.getEmployeeAccountIdOfUser(loggedInUserId);
		return request;
	}
}
