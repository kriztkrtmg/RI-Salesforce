public with sharing class QuotingCredsRequest {
    public String uid;
    public List<QuotingCredential> agentCredentialDetailList = new List<QuotingCredential>();

    public class QuotingCredential {
        public String product,
            carrierCode,
            agentProducerCode,
            username,
            password; // This needs to be encrypted and base64Encoded when sent
    }
}