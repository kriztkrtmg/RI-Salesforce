/**
 * @description Data Transfer Object (DTO) for Agent Bio API generation requests.
 *              Represents the request payload sent to the Agent Bio API.
 *
 * @author Ranjan Koirala
 */
@SuppressWarnings(
    'PMD.PropertyNamingConventions, PMD.VariableNamingConventions, PMD.TooManyFields, PMD.ExcessivePublicCount'
)
public with sharing class RI_AgentBioPayload {
    /** @description Agent's first name. Required field per API contract. */
    public String firstName { get; set; }

    /** @description Agent's last name. Required field per API contract. */
    public String lastName { get; set; }

    /** @description City where the agent is located or primarily operates. */
    public String city { get; set; }

    /** @description State where the agent is located or primarily operates. */
    public String state { get; set; }

    /** @description Number of years the agent has been in the insurance industry. */
    public Integer experienceYears { get; set; }

    /** @description List of insurance specializations (e.g., "Auto", "Home", "Life", "Commercial"). */
    public List<String> specializations { get; set; }

    /** @description List of states where the agent holds active licenses. */
    public List<String> licensedStates { get; set; }

    /** @description Name of the agency the agent represents. */
    public String agencyName { get; set; }

    /** @description List of professional certifications (e.g., "CPCU", "CIC", "ARM"). */
    public List<String> certifications { get; set; }

    /** @description Description of the agent's community involvement and volunteer work. */
    public String communityInvolvement { get; set; }

    /** @description Agent's approach to client service and relationship building. */
    public String approach { get; set; }

    /** @description Description of the agent's target market and ideal client profile. */
    public String targetMarket { get; set; }

    /** @description Agent's lead generation strategy and marketing approach. */
    public String leadGenerationStrategy { get; set; }

    /** @description Unique value proposition - what makes the agent stand out. */
    public String whatMakesYouGreat { get; set; }

    /** @description Agent's marketing niche or specialty focus area. */
    public String marketingNiche { get; set; }

    /** @description Existing bio text to improve. Used when enhancing rather than generating from scratch. */
    public String bioToImprove { get; set; }

    /** @description Desired tone for the bio (e.g., "professional", "friendly", "authoritative"). */
    public String tone { get; set; }

    /** @description Maximum length of the bio. */
    public Integer maxLength { get; set; }

    /**
     * @description Default no-argument constructor.
     *              Use RI_AgentBioPayloadBuilder for fluent construction with validation.
     */
    @SuppressWarnings('PMD.EmptyStatementBlock')
    public RI_AgentBioPayload() {
    }

    /**
     * @description Validates that all required fields are populated.
     * @return List<String> List of validation error messages. Empty if valid.
     */
    public List<String> validate() {
        List<String> errors = new List<String>();

        if (String.isBlank(this.firstName)) {
            errors.add('Agent first name is required');
        }
        if (String.isBlank(this.lastName)) {
            errors.add('Agent last name is required');
        }

        return errors;
    }

    /**
     * @description Checks if the payload passes all validation rules.
     * @return Boolean True if all required fields are populated.
     */
    public Boolean isValid() {
        return this.validate().isEmpty();
    }

    /**
     * @description Checks if this is an improvement request (has existing bio to improve).
     * @return Boolean True if bioToImprove is populated.
     */
    public Boolean isImprovementRequest() {
        return String.isNotBlank(this.bioToImprove);
    }

    /**
     * @description Returns the agent's full name.
     * @return String Concatenated first and last name.
     */
    public String getFullName() {
        String first = String.isNotBlank(this.firstName) ? this.firstName : '';
        String last = String.isNotBlank(this.lastName) ? this.lastName : '';
        return (first + ' ' + last).trim();
    }
}
