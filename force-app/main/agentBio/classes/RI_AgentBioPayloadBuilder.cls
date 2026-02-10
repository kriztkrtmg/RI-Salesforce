/**
 * @description Fluent builder for constructing RI_AgentBioPayload instances.
 *              Provides a clean, readable API for setting payload fields with method chaining.
 *
 * @author Ranjan Koirala
 */
@SuppressWarnings('PMD.TooManyFields, PMD.ExcessivePublicCount')
public without sharing class RI_AgentBioPayloadBuilder {
    private String firstName;
    private String lastName;
    private String city;
    private String state;
    private Integer experienceYears;
    private List<String> specializations;
    private List<String> licensedStates;
    private String agencyName;
    private List<String> certifications;
    private String communityInvolvement;
    private String approach;
    private String targetMarket;
    private String leadGenerationStrategy;
    private String whatMakesYouGreat;
    private String marketingNiche;
    private String bioToImprove;
    private String tone;
    private Integer maxLength;

    /**
     * @description Creates a new builder instance with all fields unset.
     *              Chain withXxx() methods to set desired fields, then call build().
     */
    @SuppressWarnings('PMD.EmptyStatementBlock')
    public RI_AgentBioPayloadBuilder() {
    }

    /**
     * @description Sets the agent's first name. Required field.
     * @param val The first name to set.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withFirstName(String val) {
        this.firstName = val;
        return this;
    }

    /**
     * @description Sets the agent's last name. Required field.
     * @param val The last name to set.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withLastName(String val) {
        this.lastName = val;
        return this;
    }

    /**
     * @description Sets the city where the agent operates.
     * @param val The city to set.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withCity(String val) {
        this.city = val;
        return this;
    }

    /**
     * @description Sets the state where the agent operates.
     * @param val The state to set (e.g., "TX", "CA").
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withState(String val) {
        this.state = val;
        return this;
    }

    /**
     * @description Sets the agent's years of experience in the insurance industry.
     * @param val The number of years of experience.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withExperienceYears(Integer val) {
        this.experienceYears = val;
        return this;
    }

    /**
     * @description Sets the agent's insurance specializations.
     *              Creates a defensive copy of the provided list.
     * @param val List of specializations (e.g., "Auto", "Home", "Life").
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withSpecializations(List<String> val) {
        this.specializations = val != null ? new List<String>(val) : null;
        return this;
    }

    /**
     * @description Sets the states where the agent is licensed.
     *              Creates a defensive copy of the provided list.
     * @param val List of state codes where the agent holds licenses.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withLicensedStates(List<String> val) {
        this.licensedStates = val != null ? new List<String>(val) : null;
        return this;
    }

    /**
     * @description Sets the name of the agent's agency.
     * @param val The agency name to set.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withAgencyName(String val) {
        this.agencyName = val;
        return this;
    }

    /**
     * @description Sets the agent's professional certifications.
     *              Creates a defensive copy of the provided list.
     * @param val List of certifications (e.g., "CPCU", "CIC", "ARM").
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withCertifications(List<String> val) {
        this.certifications = val != null ? new List<String>(val) : null;
        return this;
    }

    /**
     * @description Sets the agent's community involvement description.
     * @param val Description of community activities and volunteer work.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withCommunityInvolvement(String val) {
        this.communityInvolvement = val;
        return this;
    }

    /**
     * @description Sets the agent's client service approach.
     * @param val Description of how the agent approaches client relationships.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withApproach(String val) {
        this.approach = val;
        return this;
    }

    /**
     * @description Sets the agent's target market description.
     * @param val Description of the ideal client profile and target demographics.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withTargetMarket(String val) {
        this.targetMarket = val;
        return this;
    }

    /**
     * @description Sets the agent's lead generation strategy.
     * @param val Description of marketing and lead generation approach.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withLeadGenerationStrategy(String val) {
        this.leadGenerationStrategy = val;
        return this;
    }

    /**
     * @description Sets what makes the agent exceptional.
     * @param val Description of unique value proposition and differentiators.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withWhatMakesYouGreat(String val) {
        this.whatMakesYouGreat = val;
        return this;
    }

    /**
     * @description Sets the agent's marketing niche.
     * @param val Description of specialty focus area in marketing.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withMarketingNiche(String val) {
        this.marketingNiche = val;
        return this;
    }

    /**
     * @description Sets an existing bio to improve rather than generating from scratch.
     * @param val The existing bio text to enhance.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withBioToImprove(String val) {
        this.bioToImprove = val;
        return this;
    }

    /**
     * @description Sets the tone for the agent bio payload.
     * @param val The tone to set (e.g., "professional", "friendly", "authoritative").
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withTone(String val) {
        this.tone = val;
        return this;
    }

    /**
     * @description Sets the maximum length of the bio.
     * @param val The maximum length of the bio.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder withMaxLength(Integer val) {
        this.maxLength = val;
        return this;
    }

    /**
     * @description Resets all builder fields to null, allowing reuse of the builder instance.
     * @return RI_AgentBioPayloadBuilder This builder instance for method chaining.
     */
    public RI_AgentBioPayloadBuilder reset() {
        this.firstName = null;
        this.lastName = null;
        this.city = null;
        this.state = null;
        this.experienceYears = null;
        this.specializations = null;
        this.licensedStates = null;
        this.agencyName = null;
        this.certifications = null;
        this.communityInvolvement = null;
        this.approach = null;
        this.targetMarket = null;
        this.leadGenerationStrategy = null;
        this.whatMakesYouGreat = null;
        this.marketingNiche = null;
        this.bioToImprove = null;
        this.tone = null;
        this.maxLength = null;
        return this;
    }

    /**
     * @description Builds the payload from the configured fields without validation.
     *              Use buildWithValidation() if you need to ensure required fields are set.
     * @return RI_AgentBioPayload The constructed payload instance.
     */
    public RI_AgentBioPayload build() {
        return constructPayload();
    }

    /**
     * @description Builds the payload with validation of required fields.
     * @return RI_AgentBioPayload The constructed and validated payload instance.
     * @throws PayloadValidationException If required fields (firstName, lastName) are missing.
     */
    public RI_AgentBioPayload buildWithValidation() {
        RI_AgentBioPayload payload = constructPayload();
        List<String> errors = payload.validate();

        if (!errors.isEmpty()) {
            throw new PayloadValidationException('Payload validation failed: ' + String.join(errors, '; '));
        }

        return payload;
    }

    /**
     * @description Internal method to construct the payload object from builder fields.
     * @return RI_AgentBioPayload The constructed payload instance.
     */
    private RI_AgentBioPayload constructPayload() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();
        payload.firstName = this.firstName;
        payload.lastName = this.lastName;
        payload.city = this.city;
        payload.state = this.state;
        payload.experienceYears = this.experienceYears;
        payload.specializations = this.specializations;
        payload.licensedStates = this.licensedStates;
        payload.agencyName = this.agencyName;
        payload.certifications = this.certifications;
        payload.communityInvolvement = this.communityInvolvement;
        payload.approach = this.approach;
        payload.targetMarket = this.targetMarket;
        payload.leadGenerationStrategy = this.leadGenerationStrategy;
        payload.whatMakesYouGreat = this.whatMakesYouGreat;
        payload.marketingNiche = this.marketingNiche;
        payload.bioToImprove = this.bioToImprove;
        payload.tone = this.tone;
        payload.maxLength = this.maxLength;
        return payload;
    }

    /**
     * @description Exception thrown when payload validation fails during build.
     */
    public class PayloadValidationException extends Exception {
    }
}
