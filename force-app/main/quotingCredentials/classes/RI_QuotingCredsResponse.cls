public with sharing class RI_QuotingCredsResponse {
    public List<QuotingCredential> quotingCredentials = new List<QuotingCredential>();
    public class QuotingCredential {
        public String id, //external ID from API
            product,
            carrierCode,
            agentProducerCode,
            username,
            password; // This needs to be encrypted and base64Encoded when coming back
    }
}