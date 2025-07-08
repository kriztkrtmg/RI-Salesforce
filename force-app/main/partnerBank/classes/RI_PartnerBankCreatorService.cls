/**
 * @description Service class to create partner bank records
 */
public without sharing class RI_PartnerBankCreatorService {
    /**
     * @description Create a new partner record
     * @param partnerData Map containing partner field values
     * @return String Partner Id if successful, error message if failed
     */
    @AuraEnabled
    public static String createPartner(Map<String, Object> partnerData) {
        try {
            if (!Schema.sObjectType.Partner__c.isCreateable()) {
                throw new AuraHandledException('You do not have permission to create Partner records');
            }

            Partner__c newPartner = new Partner__c();

            // Set fields from partnerData map
            setBasicFields(newPartner, partnerData);
            setAddressFields(newPartner, partnerData);

            // Set default fields
            newPartner.Partner_Bank__c = true;
            newPartner.Claim_Status__c = 'Unclaimed';
            newPartner.Creation_Source__c = 'Partner Bank';

            insert newPartner;
            return newPartner.Id;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating partner: ' + e.getMessage());
        }
    }

    private static void setBasicFields(Partner__c partner, Map<String, Object> data) {
        Map<String, String> stringFields = new Map<String, String>{
            'Name' => 'Name',
            'Email__c' => 'Email__c',
            'Phone__c' => 'Phone__c',
            'Partner_Type__c' => 'Partner_Type__c',
            'Job_Title__c' => 'Job_Title__c',
            'Stage__c' => 'Stage__c',
            'Partner_Notes__c' => 'Partner_Notes__c',
            'Source__c' => 'Source__c',
            'Partner_Profile_Link__c' => 'Partner_Profile_Link__c'
        };

        for (String key : stringFields.keySet()) {
            if (data.containsKey(key) && data.get(key) != null) {
                partner.put(stringFields.get(key), (String) data.get(key));
            }
        }

        // Handle date field separately
        if (data.containsKey('Next_Followup_Date__c') && data.get('Next_Followup_Date__c') != null) {
            String dateString = (String) data.get('Next_Followup_Date__c');
            if (String.isNotBlank(dateString)) {
                partner.Next_Followup_Date__c = Date.valueOf(dateString);
            }
        }
    }

    private static void setAddressFields(Partner__c partner, Map<String, Object> data) {
        Map<String, String> addressFields = new Map<String, String>{
            'street' => 'Partner_Full_Address__Street__s',
            'city' => 'Partner_Full_Address__City__s',
            'state' => 'Partner_Full_Address__StateCode__s',
            'postalCode' => 'Partner_Full_Address__PostalCode__s',
            'country' => 'Partner_Full_Address__CountryCode__s'
        };

        for (String key : addressFields.keySet()) {
            if (data.containsKey(key) && data.get(key) != null) {
                partner.put(addressFields.get(key), (String) data.get(key));
            }
        }
    }
}
