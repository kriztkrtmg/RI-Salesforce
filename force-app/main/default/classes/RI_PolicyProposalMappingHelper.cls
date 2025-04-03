public with sharing class RI_PolicyProposalMappingHelper {

  @SuppressWarnings('PMD.ApexCRUDViolation')
  public static void createPolicyToProposalMappings(Proposed_Carrier__c[] proposedCarriers) {
    List<Superseding_Policy_Proposal_Mapping__c> policyProposalMappings = new List<Superseding_Policy_Proposal_Mapping__c>();
        Set<Id> policyIds = new Set<Id>();
        for(Proposed_Carrier__c proposal: proposedCarriers) {
          policyIds.add(proposal.Policy__c);
        }

        // Fetch superseding policies those have current policies as well
        List<VRNA__Policy__c> supersedingPolicies = [SELECT Id, VRNA__Prior_Expired_Policy__c, VRNA__Prior_Expired_Policy__r.VRNA__Prior_Expired_Policy__c FROM VRNA__Policy__c WHERE Id IN :policyIds AND VRNA__Prior_Expired_Policy__c != null];

        Map<Id, VRNA__Policy__c>policyIdRecordMap = new Map<Id, VRNA__Policy__c>();
        for(VRNA__Policy__c policy : supersedingPolicies) {
          policyIdRecordMap.put(policy.Id, policy);
        }
        
        List<Superseding_Policy_Proposal_Mapping__c> proposalMappingsToInsert = new List<Superseding_Policy_Proposal_Mapping__c>();

        for(Proposed_Carrier__c proposal: proposedCarriers) {
          VRNA__Policy__c supersedingPolicy = policyIdRecordMap.get(proposal.Policy__c);

          // Create the mapping record only if current record is present.
          if (supersedingPolicy != null) {
            Id currentPolicyId = supersedingPolicy.VRNA__Prior_Expired_Policy__c;
            Id priorPolicyId = supersedingPolicy.VRNA__Prior_Expired_Policy__r.VRNA__Prior_Expired_Policy__c;
  
            Superseding_Policy_Proposal_Mapping__c proposalMapping = new Superseding_Policy_Proposal_Mapping__c(
              Carrier_Proposal__c = proposal.Id,
              Current_Policy__c = currentPolicyId,
              Prior_Policy__c = priorPolicyId,
              Superseding_Policy__c = proposal.Policy__c,
              Issuing_Carrier__c = proposal.Carrier_Name__c
            );
  
            proposalMappingsToInsert.add(proposalMapping);
          }
        }

        if(proposalMappingsToInsert.size() > 0) {
          insert proposalMappingsToInsert;
        }
    }
}
