/**
 * @description Helper class for managing quoting credentials in the system. Provides utility methods for
 * encrypting passwords, creating carrier credential wrappers, and managing user-specific quoting credentials.
 * This class handles the encryption of sensitive data and provides methods to interact with carrier
 * credential management.
 * @author Tridev
 * @since 1.0
 */
public with sharing class RI_QuotingCredsHelper {
    /**
     * @description Encrypts and encodes a password using the organization's settings.
     * @param pass The password to encrypt and encode.
     * @return The encrypted and encoded password.
     */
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

    /**
     * @description Decrypts and decodes a password using the organization's settings.
     * @param password The password to decrypt and decode.
     * @return The decrypted and decoded password.
     */
    public static String decryptAndDecodePassword(String password) {
        Renegade_Org_Settings__c orgSettings = Renegade_Org_Settings__c.getOrgDefaults();
        Blob targetBlob = EncodingUtil.base64Decode(password);
        Blob ivBlob = EncodingUtil.base64Decode(orgSettings.Enigma_IV__c);
        Blob aesKeyBlob = EncodingUtil.base64Decode(orgSettings.Enigma_Key__c);
        Blob decryptedData = Crypto.decrypt('AES256', aesKeyBlob, ivBlob, targetBlob);
        return decryptedData.toString();
    }

    /**
     * @description Helper method to create carrier credential wrappers from a list of carriers and existing credentials.
     * @param availableCarriers List of available carriers to create wrappers for
     * @param existingCarrierCodes Set of carrier codes that already have credentials
     * @return List of CarrierCredentialsWrapper objects
     */
    public static List<RI_QuotingCredsController.CarrierCredentialsWrapper> createCarrierWrappers(
        List<RI_LOBCarrier> availableCarriers,
        Set<String> existingCarrierCodes
    ) {
        List<RI_QuotingCredsController.CarrierCredentialsWrapper> carriersWrapper = new List<RI_QuotingCredsController.CarrierCredentialsWrapper>();
        Map<String, Carrier_Credential_Management__mdt> carrierCredMetadata = Carrier_Credential_Management__mdt.getAll();

        for (RI_LOBCarrier lobCarrier : availableCarriers) {
            RI_QuotingCredsController.CarrierCredentialsWrapper wrapper = new RI_QuotingCredsController.CarrierCredentialsWrapper();
            wrapper.id = lobCarrier.carrierCode;
            wrapper.imageurl = lobCarrier.carrierLogo;
            wrapper.carriername = lobCarrier.carrierName;
            wrapper.carriercode = lobCarrier.carrierCode;
            wrapper.setlogin = existingCarrierCodes.contains(lobCarrier.carrierCode) ? false : true;
            if (carrierCredMetadata != null && carrierCredMetadata.containsKey(lobCarrier.carrierCode)) {
                wrapper.subCodeLabel = 'Enter ' + carrierCredMetadata.get(lobCarrier.carrierCode).SubCode_Label__c;
            }
            carriersWrapper.add(wrapper);
        }
        return carriersWrapper;
    }

    /**
     * @description Returns all quoting credentials for a given user and carrier code.
     * @param userId The user Id.
     * @param carrierCode The carrier code (providerId).
     * @return List of QuotingCredential objects for the user and carrier.
     */
    public static List<RI_QuotingCredsResponse.QuotingCredential> getAllQuotingCredBasedOnUserIdAndCarrierCode(
        String userId,
        String carrierCode
    ) {
        RI_QuotingCredsResponse allCredentialsForTheUser = RI_QuotingCredsService.getAllQuotingCredForUserGETCall(
            userId
        );

        List<RI_QuotingCredsResponse.QuotingCredential> filteredQuotingCredentialsBasedOnCarrierCode = new List<RI_QuotingCredsResponse.QuotingCredential>();
        //Filtering based on the providerId which is the carrierCode
        for (RI_QuotingCredsResponse.QuotingCredential qCred : allCredentialsForTheUser.quotingCredentials) {
            if (qCred.carrierCode == carrierCode) {
                filteredQuotingCredentialsBasedOnCarrierCode.add(qCred);
            }
        }
        return filteredQuotingCredentialsBasedOnCarrierCode;
    }

    /**
     * @description Returns the set of carrier codes for which the user already has quoting credentials, for the given carriers and LOB code.
     * @param availableCarriers The list of carriers to check.
     * @param lobCode The line of business code (e.g., 'HOME', 'AUTO').
     * @return Set of carrier codes (String) for which credentials exist for the user.
     */
    public static Set<String> getUserCredentialedCarrierCodesByLob(
        List<RI_LOBCarrier> availableCarriers,
        String lobCode
    ) {
        String userId = UserInfo.getUserId();
        List<String> carrierCodes = new List<String>();
        for (RI_LOBCarrier lobCarrier : availableCarriers) {
            carrierCodes.add(lobCarrier.carrierCode);
        }
        String carrierCodesString = String.join(carrierCodes, ',');

        RI_QuotingCredsResponse userCredentials = RI_QuotingCredsService.makeGetSpecificCredsGETCall(
            userId,
            carrierCodesString,
            lobCode
        );
        Set<String> userCredentialedCarrierCodes = new Set<String>();
        if (userCredentials != null && userCredentials.quotingCredentials != null) {
            for (RI_QuotingCredsResponse.QuotingCredential creds : userCredentials.quotingCredentials) {
                userCredentialedCarrierCodes.add(creds.carrierCode);
            }
        }
        return userCredentialedCarrierCodes;
    }
}
