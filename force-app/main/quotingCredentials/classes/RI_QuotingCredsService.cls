/**
 * @description       : 
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : 
 * @last modified on  : 06-03-2025
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public with sharing class RI_QuotingCredsService {
	public static final String QUOTING_CREDS_ENDPOINT = '/enigma/api/v1/credentials';
	public static final String QUOTING_CREDS_UID = '/uid/';
	static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
	public static final String HOME_PRODUCT = 'HOME';
	public static final String CARRIER_CODES = 'carrierCodes';
	public static RI_QuotingCredsResponse makeQuoteCredsPOSTCall(RI_QuotingCredsRequest credsRequest) {
		RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
		params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + QUOTING_CREDS_ENDPOINT);
		params.setPayload(JSON.serialize(credsRequest));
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
		RI_QuotingCredsResponse responseWrapper = new RI_QuotingCredsResponse();
		List<RI_QuotingCredsResponse.QuotingCredential> creds = (List<RI_QuotingCredsResponse.QuotingCredential>) JSON.deserialize(
			response,
			List<RI_QuotingCredsResponse.QuotingCredential>.class
		);
		responseWrapper.quotingCredentials = creds;
		return responseWrapper;
	}

	public static RI_QuotingCredsResponse makeQuoteCredsPUTCall(RI_QuotingCredsRequest credsRequest) {
		RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
		params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + QUOTING_CREDS_ENDPOINT);
		params.setPayload(JSON.serialize(credsRequest));
		params.setHeaderMap(
			new Map<String, Object>{
				'Content-Type' => 'application/json',
				'Accept' => '*/*',
				'Accept-Encoding' => 'gzip, deflate, br',
				'Connection' => 'keep-alive'
			}
		);
		params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
		String response = (String) RI_HttpCalloutUtility.doPut(params);
		RI_QuotingCredsResponse responseWrapper = new RI_QuotingCredsResponse();
		List<RI_QuotingCredsResponse.QuotingCredential> creds = (List<RI_QuotingCredsResponse.QuotingCredential>) JSON.deserialize(
			response,
			List<RI_QuotingCredsResponse.QuotingCredential>.class
		);
		System.debug('response string - ' + response);
		System.debug(creds);
		responseWrapper.quotingCredentials = creds;
		System.debug(responseWrapper);
		return responseWrapper;
	}

	public static String makeQuoteCredsDELETECall(String userId, String recordId) {
		RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
		params.setUrlOrNamedCredential(
			settings.Renegade_Base_URL__c +
				QUOTING_CREDS_ENDPOINT +
				QUOTING_CREDS_UID +
				userId +
				'/recordId/' +
				recordId
		);
		params.setHeaderMap(
			new Map<String, Object>{
				'Content-Type' => 'application/json',
				'Accept' => '*/*',
				'Accept-Encoding' => 'gzip, deflate, br',
				'Connection' => 'keep-alive'
			}
		);
		params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
		String response = (String) RI_HttpCalloutUtility.doDelete(params);

		return response;
	}

	public static RI_QuotingCredsResponse makeGetSpecificCredsGETCall(Id userId, String carrierCode) {
		return makeGetSpecificCredsGETCall(userId, carrierCode, HOME_PRODUCT);
	}

	public static RI_QuotingCredsResponse makeGetSpecificCredsGETCall(Id userId, String carrierCodes, String product) {
		RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
		String fullUrl = settings.Renegade_Base_URL__c +
				QUOTING_CREDS_ENDPOINT +
				QUOTING_CREDS_UID +
				userId +
				'/product/' +
				product +
				'?' +
				CARRIER_CODES +
				'=' +
				carrierCodes;
		
		params.setUrlOrNamedCredential(fullUrl);
		Logger.debug('@@Full URL: ' + fullUrl);
		params.setHeaderMap(
			new Map<String, Object>{
				'Content-Type' => 'application/json',
				'Accept' => '*/*',
				'Accept-Encoding' => 'gzip, deflate, br',
				'Connection' => 'keep-alive'
			}
		);
		params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
		
		String response;
		try {
			response = (String) RI_HttpCalloutUtility.doGet(params);
			Logger.debug('@@Raw response: ' + response);
		} catch (Exception ex) {
			Logger.error('HTTP callout failed: ' + ex.getMessage(), ex);
			throw new CalloutException('Failed to get credentials: ' + ex.getMessage());
		}
		
		RI_QuotingCredsResponse responseWrapper = new RI_QuotingCredsResponse();
		
		if (String.isBlank(response)) {
			Logger.debug('@@Empty response, returning empty credentials');
			responseWrapper.quotingCredentials = new List<RI_QuotingCredsResponse.QuotingCredential>();
			return responseWrapper;
		}
		
		try {
			List<RI_QuotingCredsResponse.QuotingCredential> creds = (List<RI_QuotingCredsResponse.QuotingCredential>) JSON.deserialize(
				response,
				List<RI_QuotingCredsResponse.QuotingCredential>.class
			);
			responseWrapper.quotingCredentials = creds;
			Logger.debug('@@Successfully deserialized ' + creds.size() + ' credentials');
		} catch (Exception ex) {
			Logger.error('JSON deserialization failed for response: ' + response, ex);
			Logger.error('Deserialization error: ' + ex.getMessage());
			// Return empty credentials instead of failing
			responseWrapper.quotingCredentials = new List<RI_QuotingCredsResponse.QuotingCredential>();
		}
		
		Logger.saveLog();
		return responseWrapper;
	}

	public static RI_QuotingCredsResponse getAllQuotingCredForUserGETCall(Id userId) {
		RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
		params.setUrlOrNamedCredential(
			settings.Renegade_Base_URL__c + QUOTING_CREDS_ENDPOINT + QUOTING_CREDS_UID + userId
		);
		params.setHeaderMap(
			new Map<String, Object>{
				'Content-Type' => 'application/json',
				'Accept' => '*/*',
				'Accept-Encoding' => 'gzip, deflate, br',
				'Connection' => 'keep-alive'
			}
		);
		params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
		String response = (String) RI_HttpCalloutUtility.doGet(params);
		RI_QuotingCredsResponse responseWrapper = new RI_QuotingCredsResponse();
		List<RI_QuotingCredsResponse.QuotingCredential> creds = (List<RI_QuotingCredsResponse.QuotingCredential>) JSON.deserialize(
			response,
			List<RI_QuotingCredsResponse.QuotingCredential>.class
		);
		System.debug('response string - ' + response);
		System.debug(creds);
		responseWrapper.quotingCredentials = creds;
		System.debug(responseWrapper);
		return responseWrapper;
	}

	public static String getToken() {
		return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
	}
}
