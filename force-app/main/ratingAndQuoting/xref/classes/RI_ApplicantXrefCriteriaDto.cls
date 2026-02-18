/**
 * @description DTO/Schema class that holds the criteria information for Applicant Xref operations.
 *              This class encapsulates the criteria used to create, patch, and fetch Applicant Xref records.
 * @group Rating and Quoting - Xref
 */
public class RI_ApplicantXrefCriteriaDto {
    
    /**
     * @description The Account ID associated with the applicant
     */
    @AuraEnabled
    public String accountId { get; set; }
    
    /**
     * @description List of Policy IDs associated with this criteria
     */
    @AuraEnabled
    public List<String> policyIds { get; set; }
    
    /**
     * @description List of Policy Types (e.g., AUTO, HOME, DWELLING_FIRE)
     */
    @AuraEnabled
    public List<String> policyTypes { get; set; }
    
    /**
     * @description List of Superseding Policy IDs (policies that replace previous ones)
     */
    @AuraEnabled
    public List<String> supersededPolicyIds { get; set; }
    
    /**
     * @description Default constructor initializing empty lists
     */
    public RI_ApplicantXrefCriteriaDto() {
        this.policyIds = new List<String>();
        this.policyTypes = new List<String>();
        this.supersededPolicyIds = new List<String>();
    }
    
    /**
     * @description Builder pattern for fluent API
     */
    public class Builder {
        private RI_ApplicantXrefCriteriaDto dto;
        
        /**
         * @description Initializes a new Builder instance with an empty DTO
         */
        public Builder() {
            this.dto = new RI_ApplicantXrefCriteriaDto();
        }
        
        /**
         * @description Sets the Account ID for the criteria
         * @param accountId The Account ID to set
         * @return Builder The builder instance for method chaining
         */
        public Builder withAccountId(String accountId) {
            this.dto.accountId = accountId;
            return this;
        }
        
        /**
         * @description Sets the list of Policy IDs for the criteria
         * @param policyIds The list of Policy IDs to set
         * @return Builder The builder instance for method chaining
         */
        public Builder withPolicyIds(List<String> policyIds) {
            this.dto.policyIds = policyIds != null ? policyIds : new List<String>();
            return this;
        }
        
        /**
         * @description Adds a single Policy ID to the criteria
         * @param policyId The Policy ID to add
         * @return Builder The builder instance for method chaining
         */
        public Builder addPolicyId(String policyId) {
            if (String.isNotBlank(policyId)) {
                this.dto.policyIds.add(policyId);
            }
            return this;
        }
        
        /**
         * @description Sets the list of Policy Types for the criteria
         * @param policyTypes The list of Policy Types to set
         * @return Builder The builder instance for method chaining
         */
        public Builder withPolicyTypes(List<String> policyTypes) {
            this.dto.policyTypes = policyTypes != null ? policyTypes : new List<String>();
            return this;
        }
        
        /**
         * @description Adds a single Policy Type to the criteria
         * @param policyType The Policy Type to add
         * @return Builder The builder instance for method chaining
         */
        public Builder addPolicyType(String policyType) {
            if (String.isNotBlank(policyType)) {
                this.dto.policyTypes.add(policyType);
            }
            return this;
        }
        
        /**
         * @description Sets the list of Superseded Policy IDs for the criteria
         * @param supersededPolicyIds The list of Superseded Policy IDs to set
         * @return Builder The builder instance for method chaining
         */
        public Builder withSupersededPolicyIds(List<String> supersededPolicyIds) {
            this.dto.supersededPolicyIds = supersededPolicyIds != null ? supersededPolicyIds : new List<String>();
            return this;
        }
        
        /**
         * @description Adds a single Superseded Policy ID to the criteria
         * @param supersededPolicyId The Superseded Policy ID to add
         * @return Builder The builder instance for method chaining
         */
        public Builder addSupersededPolicyId(String supersededPolicyId) {
            if (String.isNotBlank(supersededPolicyId)) {
                this.dto.supersededPolicyIds.add(supersededPolicyId);
            }
            return this;
        }
        
        /**
         * @description Builds and returns the DTO instance
         * @return RI_ApplicantXrefCriteriaDto The constructed DTO
         */
        public RI_ApplicantXrefCriteriaDto build() {
            return this.dto;
        }
    }


    /**
     * @description Creates a unique key for this criteria based on AccountId and PolicyType
     * @param policyType The specific policy type to generate key for
     * @return String The generated xref key
     */
    public String generateXrefKey(String policyType) {
        if (String.isBlank(this.accountId) || String.isBlank(policyType)) {
            return null;
        }
        return this.accountId + '_' + policyType;
    }
    
    /**
     * @description Validates the criteria has minimum required fields for creation
     * @return Boolean True if valid, false otherwise
     */
    public Boolean isValidForCreate() {
        return String.isNotBlank(this.accountId) 
            && this.policyIds != null 
            && !this.policyIds.isEmpty()
            && this.policyTypes != null 
            && !this.policyTypes.isEmpty();
    }
    
    /**
     * @description Validates the criteria has minimum required fields for fetching
     * @return Boolean True if valid, false otherwise
     */
    public Boolean isValidForFetch() {
        return String.isNotBlank(this.accountId) 
            && this.policyTypes != null 
            && !this.policyTypes.isEmpty();
    }
}
