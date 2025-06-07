/**
 * @description Service class for handling document requests to external systems.
 * Manages HTTP callouts for document requests and processes responses.
 * @author            : Nabin Shrestha
 * @group             : Document Request
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_DocumentRequestService {
	public static final String DOCUMENT_REQUEST_ENDPOINT = '/precis/impl/api/v1/outboundleads/documents';
	static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();

	/**
	 * @description Makes a callout to the document request endpoint with the provided payload
	 * @param requestWrapper The document request payload to send
	 * @return ResponseWrapper The response from the document request service
	 */
	public static ResponseWrapper makeDocumentRequestCallout(RI_DocumentRequestPayload requestWrapper) {
		RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
		params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + DOCUMENT_REQUEST_ENDPOINT);
		params.setPayload(JSON.serialize(requestWrapper));
		params.setHeaderMap(
			new Map<String, Object>{
				'Content-Type' => 'application/json',
				'Accept' => '*/*',
				'Accept-Encoding' => 'gzip, deflate, br',
				'Connection' => 'keep-alive'
			}
		);

		params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);

		String response = (String) RI_HttpCalloutUtility.doPost(params);
		ResponseWrapper resWrapper = new ResponseWrapper();
		try {
			resWrapper = (ResponseWrapper) JSON.deserialize(response, ResponseWrapper.class);
		} catch (Exception ex) {
			Logger.error(ex.getMessage(), ex);
			Logger.saveLog();

			resWrapper.status = null;
			resWrapper.status = null;
			resWrapper.data = new RI_DocumentResponsePayload();
		}
		return resWrapper;
	}

	/**
	 * @description Retrieves the authentication token for API calls
	 * @return String The Bearer token for authentication
	 */
	static String getToken() {
		String accessToken =
			'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
		return accessToken;
	}

	/**
	 * @description Inner class representing the response from the document request service
	 */
	public class ResponseWrapper {
		public Integer status;
		public String httpStatus;
		public RI_DocumentResponsePayload data;
	}
}
