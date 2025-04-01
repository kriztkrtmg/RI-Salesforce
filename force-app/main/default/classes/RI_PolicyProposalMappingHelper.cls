public with sharing class RI_PolicyProposalMappingHelper {

  @SuppressWarnings('PMD.ApexCRUDViolation')
  public static void createPolicyToProposalMappings(VRNA__Policy__c[] supersedingPolicies) {
    List<Superseding_Policy_Proposal_Mapping__c> policyProposalMappings = new List<Superseding_Policy_Proposal_Mapping__c>();
        List<VRNA__Policy__c> eligiblePolicies = new List<VRNA__Policy__c>();

        Map<Id, Id>currentToSupersededPolicyId = new Map<Id, Id>();

        for (VRNA__Policy__c policy : supersedingPolicies) {
          if(policy.VRNA__Prior_Expired_Policy__c != null) {
            eligiblePolicies.add(policy);
            currentToSupersededPolicyId.put(policy.VRNA__Prior_Expired_Policy__c, policy.Id);
          }
        }

        List<Proposed_Carrier__c> carrierProposals = [ SELECT Id, Policy__c, Policy__r.VRNA__Prior_Expired_Policy__c, Carrier_Name__c FROM Proposed_Carrier__c WHERE Policy__c IN :currentToSupersededPolicyId.keySet() ];
        for (Proposed_Carrier__c proposal : carrierProposals) {
          Superseding_Policy_Proposal_Mapping__c proposalMapping = new Superseding_Policy_Proposal_Mapping__c(
            Carrier_Proposal__c = proposal.Id,
            Current_Policy__c = proposal.Policy__c,
            Prior_Policy__c = proposal.Policy__r.VRNA__Prior_Expired_Policy__c,
            Superseding_Policy__c = currentToSupersededPolicyId.get(proposal.Policy__c),
            Issuing_Carrier__c = proposal.Carrier_Name__c
          );
          policyProposalMappings.add(proposalMapping);
        }

        if(policyProposalMappings.size() > 0) {
          insert policyProposalMappings;
        }
    }
}