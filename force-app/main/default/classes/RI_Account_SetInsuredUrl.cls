public class RI_Account_SetInsuredUrl {
    
    // Define the fields to be queried for Account
    private static Set<String> fieldListForAccount = new Set<String>{
        'Id',
        'Name',    		
        'VRNA__First_Name__c',
        'VRNA__Last_Name__c', 
        'VRNA__Email__c',     
        'Phone',
        'VRNA__Primary_Producer__c',
        'VRNA__Primary_Producer__r.Name',
        'VRNA__Primary_Producer__r.Phone',
        'VRNA__Primary_Producer__r.Email',
        'VRNA__Account_Manager__c',
        'VRNA__Account_Manager__r.Name',
        'VRNA__Account_Manager__r.Phone',
        'VRNA__Account_Manager__r.Email',
        'OwnerId',
        'Owner.Name',
        'Owner.Phone',
        'Owner.Email',
        'Insured_App_Link__c'
    };
        
    // Inner class to hold producer details
    private class ProducerDetails {
        private String agentName;
        private String agentPhone;
        private String agentEmail;

    	// Constructor to initialize agent details
        private ProducerDetails(String name, String phone, String email) {
            this.agentName = name;
            this.agentPhone = phone;
            this.agentEmail = email;
        }
	}
    
    @InvocableMethod
    public static void SetInsuredUrl(List<Id> accountIds) {
        
        // Retrieve custom label value for base URL
        String baseUrl = Label.Insured_App_Base_URL;
        
        String accountIdStr = '';
        for (Id accId : accountIds) {
            if (accountIdStr != '') {
                accountIdStr += ',';
            }
            accountIdStr += '\'' + accId + '\'';
        }
        
        // Construct the query dynamically
        String query = 'SELECT ' + String.join(fieldListForAccount, ',') + ' FROM Account WHERE Id IN (' + accountIdStr + ')';

        // Execute the query to get the Account record
        List<Account> accounts = Database.query(query);
        
        for (Account acc : accounts) {
            // Get the producer details from Account record
        	ProducerDetails producerDetails = getProducerDetails(acc);
            
            // Construct metadata map
            Map<String, Object> metaData = new Map<String, Object> {
                'accountId' => acc.Id,
                'fullName' => acc.Name,
                'firstName' => acc.VRNA__First_Name__c,
                'lastName' => acc.VRNA__Last_Name__c,
                'email' => acc.VRNA__Email__c,
                'phone' => acc.Phone,
                'agent' => new Map<String, Object> {
                    'agentName' => producerDetails.agentName,
                    'agentPhone' => producerDetails.agentPhone,
                    'agentEmail' => producerDetails.agentEmail
                }      
            };
                
            // Serialize metadata and encrypt it
            String plainText = JSON.serialize(metaData);
            String encryptedString = RI_Utils.encryptString(plainText);
        
            // Convert the encrypted string to URL-safe format
            String encryptedStringClean = convertToUrlSafe(encryptedString);
        
            // Build the full URL
            String fullUrl = (baseUrl != null && encryptedStringClean != null) ? baseUrl + encryptedStringClean : null;
        
            // Update Account if the fullUrl have Value 
            if (fullUrl != null) {
                acc.Insured_App_Link__c = fullUrl;
                try {
                    update acc;
                    System.debug('Account updated with Insured URL: ' + fullUrl);
                } catch (DmlException e) {
                    System.debug('Error updating Account: ' + e.getMessage());
                }
            } else {
                System.debug('Base URL or encrypted string is null, skipping update.');
            }

        }
    }
    
    private static String convertToUrlSafe(String result) {
        result = result.replace('+', '.');
        result = result.replace('/', '_');
        result = result.replace('=', '-');
        return result;
    }

    private static ProducerDetails getProducerDetails(Account acc) {
        List<String> producerDetails = new List<String>();
        //return new ProducerDetails(null, null, null);
        if (acc.VRNA__Primary_Producer__c != null) {
            return new ProducerDetails(
                getValue(acc.VRNA__Primary_Producer__r.Name),
                getValue(acc.VRNA__Primary_Producer__r.Phone),
                getValue(acc.VRNA__Primary_Producer__r.Email)
        );
            
        } else if (acc.VRNA__Account_Manager__c != null) {
            return new ProducerDetails(
                getValue(acc.VRNA__Account_Manager__r.Name),
                getValue(acc.VRNA__Account_Manager__r.Phone),
                getValue(acc.VRNA__Account_Manager__r.Email)
        );
            
        } else {
            return new ProducerDetails(
                getValue(acc.Owner.Name),
                getValue(acc.Owner.Phone),
                getValue(acc.Owner.Email)
        );   
        }
    }
    
    // Utility method to return value or null
    private static String getValue(String val) {
        return val != null ? val : null;
    }
    
}