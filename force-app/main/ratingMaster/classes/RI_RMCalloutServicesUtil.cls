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
                        'subcode' => cred.Sub_Code__c
                    }
                );
            }
            carrierNode.add(carrierDefinition);
        }
        return carrierNode;
    }

    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Map<String, String> buildAddressNode(Quote_Request__c quoteRequest) {
        // Try property first
        List<Property__c> properties = new List<Property__c>();
        if (quoteRequest.Property__c != null) {
            properties = RI_PropertySelector.getPropertyByIds(new List<Id>{ quoteRequest.Property__c });
        }
        Property__c propertyOnQuote;
        if (!properties.isEmpty()) {
            propertyOnQuote = properties[0];
        }

        // Policy.Risk_Address_County__c is the new source of truth (populated by
        // the multi-confirmation modal). Prefer it; fall back to Property/Account
        // for legacy policies that pre-date the field.
        String policyCounty = quoteRequest.Policy__r != null
            ? quoteRequest.Policy__r.Risk_Address_County__c
            : null;

        Map<String, String> addressNode = new Map<String, String>();
        if (propertyOnQuote != null) {
            addressNode.put('typeCode', 'MAILING_ADDRESS');
            addressNode.put('line1', propertyOnQuote.Property_Street__c);
            addressNode.put('city', propertyOnQuote.Property_City__c);
            addressNode.put('postalCode', propertyOnQuote.Property_Postal_Code__c);
            addressNode.put('stateOrProvinceCode', propertyOnQuote.Property_State__c);
            addressNode.put(
                'county',
                String.isNotBlank(policyCounty) ? policyCounty : propertyOnQuote.Property_County__c
            );
        } else if (quoteRequest.Policy__c != null && quoteRequest.Policy__r.VRNA__Account__c != null) {
            if (!Account.SObjectType.getDescribe().isAccessible()) {
                throw new SecurityException('Insufficient permissions to access Account records');
            }
            Account associatedAccount = [
                SELECT
                    Id,
                    ShippingStreet,
                    ShippingCity,
                    ShippingStateCode,
                    ShippingPostalCode,
                    ShippingCountryCode,
                    Mailing_County__c
                FROM Account
                WHERE Id = :quoteRequest.Policy__r.VRNA__Account__c
            ];
            addressNode.put('typeCode', 'MAILING_ADDRESS');
            addressNode.put('line1', associatedAccount.ShippingStreet);
            addressNode.put('city', associatedAccount.ShippingCity);
            addressNode.put('postalCode', associatedAccount.ShippingPostalCode);
            addressNode.put('stateOrProvinceCode', associatedAccount.ShippingStateCode);
            addressNode.put(
                'county',
                String.isNotBlank(policyCounty) ? policyCounty : associatedAccount.Mailing_County__c
            );
        }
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