/**
 * @description       : payload for outbound api.
 *                      ALL 3rd party that wants to use Enigma should use this payload to get encrypted credentials.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-09-2025
 **/
@SuppressWarnings('PMD.AvoidGlobalModifier')
global class RI_EnigmaRequestPayload{
    global String agentId;
    global List<String> policyTypes;
    global List<String> states;
    global List<String> carrierCodes;
}