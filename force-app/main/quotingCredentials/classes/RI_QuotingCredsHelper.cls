public with sharing class RI_QuotingCredsHelper {
    public static String encryptAndEncodePassword(String pass) {
        String passwordToSend = null;
        Renegade_Org_Settings__c orgSettings = Renegade_Org_Settings__c.getOrgDefaults();
        if (String.isNotBlank(pass)) {
            Blob targetBlob = Blob.valueOf(pass);
            Blob ivBlob = EncodingUtil.base64Decode(orgSettings.Enigma_IV__c);
            Blob aesKeyBlob = EncodingUtil.base64Decode(orgSettings.Enigma_Key__c);
            Blob encryptedData = Crypto.encrypt('AES256', aesKeyBlob, ivBlob, targetBlob);
            passwordToSend = EncodingUtil.base64Encode(encryptedData);
        }
        return passwordToSend;
    }
}