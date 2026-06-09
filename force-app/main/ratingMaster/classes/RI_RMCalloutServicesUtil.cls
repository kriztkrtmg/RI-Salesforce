/**
 * Cloned from RI_CalloutServicesUtil for ratingMaster independence.
 * Builds carrier and address nodes for Phoenix API payloads.
 */
public with sharing class RI_RMCalloutServicesUtil {
    public static List<Map<String, Object>> buildCarrierNode(Quote_Request__c quoteRequest) {
        List<Map<String, Object>> carrierNode = new List<Map<String, Object>>();
        if (String.isBlank(quoteRequest.Carrier_Codes__c)) {
            return carrierNode;
        }
        for (String carrier : quoteRequest.Carrier_Codes__c.split(',')) {
            Map<String, Object> carrierDefinition = new Map<String, Object>{
                'code' => carrier.trim(),
                'fullQuote' => !quoteRequest.Quick_Quote__c
            };
            carrierNode.add(carrierDefinition);
        }
        return carrierNode;
    }

    /**
     * prism-next variant of {@link #buildCarrierNode}. Same shape plus an optional
     * {@code agentCredential} block per carrier when a matching Agent_Carrier_Credential__c
     * exists in the supplied map.
     *
     * Password is sent as stored (AES-encrypted + base64-encoded). prism-next validates
     * the value is valid base64 at the API boundary and decrypts it later in the pipeline
     * using the shared key.
     */
    public static List<Map<String, Object>> buildPrismCarrierNode(
        Quote_Request__c quoteRequest,
        Map<String, Agent_Carrier_Credential__c> credentialsByCode
    ) {
        List<Map<String, Object>> carrierNode = new List<Map<String, Object>>();
        if (String.isBlank(quoteRequest.Carrier_Codes__c)) {
            return carrierNode;
        }
        Map<String, Agent_Carrier_Credential__c> creds = credentialsByCode == null
            ? new Map<String, Agent_Carrier_Credential__c>()
            : credentialsByCode;
        for (String raw : quoteRequest.Carrier_Codes__c.split(',')) {
            String code = raw.trim();
            Map<String, Object> carrierDefinition = new Map<String, Object>{
                'code' => code,
                'fullQuote' => !quoteRequest.Quick_Quote__c
            };
            Agent_Carrier_Credential__c cred = creds.get(code);
            if (cred != null) {
                carrierDefinition.put(
                    'agentCredential',
                    new Map<String, Object>{
                        'username' => cred.Username__c,
                        'password' => cred.Password__c,
                        'subcode' => cred.Sub_Code__c,
                        'producerName' => UserInfo.getName()
                    }
                );
            }
            carrierNode.add(carrierDefinition);
        }
        return carrierNode;
    }

    /**
     * Sources the outbound address node exclusively from the Policy's risk address
     * (Risk_Address__* compound + Risk_Address_County__c). The multi-confirmation
     * modal writes these fields, so they reflect what the user actually confirmed
     * for rating — Account.Shipping* and Property__c are intentionally ignored
     * because either can drift from the confirmed risk address.
     */
    public static Map<String, String> buildAddressNode(Quote_Request__c quoteRequest) {
        Map<String, String> addressNode = new Map<String, String>();
        if (quoteRequest == null || quoteRequest.Policy__r == null) {
            return addressNode;
        }
        VRNA__Policy__c policy = quoteRequest.Policy__r;
        addressNode.put('typeCode', 'MAILING_ADDRESS');
        addressNode.put('line1', policy.Risk_Address__Street__s);
        addressNode.put('city', policy.Risk_Address__City__s);
        addressNode.put('postalCode', policy.Risk_Address__PostalCode__s);
        addressNode.put('stateOrProvinceCode', policy.Risk_Address__StateCode__s);
        addressNode.put('county', policy.Risk_Address_County__c);
        return addressNode;
    }

    public static Map<String, Object> buildStatusTransactionNode(Quote_Request__c quoteRequest) {
        Map<String, Object> statusOfTransaction = new Map<String, Object>();
        statusOfTransaction.put('transactionId', quoteRequest.Policy__r.VRNA__Account__c);
        statusOfTransaction.put('effectiveDate', RI_PolicyHelper.determineEffectiveDate(quoteRequest));
        statusOfTransaction.put('lineOfBusiness', quoteRequest.Line_of_Business_Type__c);
        return statusOfTransaction;
    }
}
