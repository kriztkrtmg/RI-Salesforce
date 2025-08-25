/**
 * @description       : response payload for outbound api.
 *                      ALL 3rd party that makes request to Enigma with {@see RI_EnigmaRequestPayload} should expect this response payload.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-09-2025
 **/
@SuppressWarnings('PMD.AvoidGlobalModifier')
global with sharing class RI_EnigmaResponsePayload {
    /**
     * @description List of encrypted credential payloads.
     */
    global List<RI_EnigmaCredentialPayload> credentials { get; set; }
}
