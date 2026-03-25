/**
 * @description Controller class for Agent Bio generation and improvement.
 *              Exposes AuraEnabled methods for LWC components to generate or improve agent bios.
 * @author Ranjan Koirala
 */
public with sharing class RI_AgentBioController {
    /** @description Default maximum length of the bio */
    private static final Integer DEFAULT_MAX_LENGTH = 750;

    /**
     * @description Request wrapper for Agent Bio operations. Used to pass parameters from LWC.
     */
    public class AgentBioRequest {
        /** @description Agent's first name */
        @AuraEnabled
        public String firstName { get; set; }
        /** @description Agent's last name */
        @AuraEnabled
        public String lastName { get; set; }
        /** @description Agent's city */
        @AuraEnabled
        public String city { get; set; }
        /** @description Agent's state */
        @AuraEnabled
        public String state { get; set; }
        /** @description Agent's years of experience */
        @AuraEnabled
        public Integer experienceYears { get; set; }
        /** @description Agent's specializations */
        @AuraEnabled
        public List<String> specializations { get; set; }
        /** @description Agent's licensed states */
        @AuraEnabled
        public List<String> licensedStates { get; set; }
        /** @description Agent's agency name */
        @AuraEnabled
        public String agencyName { get; set; }
        /** @description Agent's certifications */
        @AuraEnabled
        public List<String> certifications { get; set; }
        /** @description Agent's community involvement */
        @AuraEnabled
        public String communityInvolvement { get; set; }
        /** @description Agent's approach */
        @AuraEnabled
        public String approach { get; set; }
        /** @description Agent's target market */
        @AuraEnabled
        public String targetMarket { get; set; }
        /** @description Agent's lead generation strategy */
        @AuraEnabled
        public String leadGenerationStrategy { get; set; }
        /** @description Agent's what makes you great */
        @AuraEnabled
        public String whatMakesYouGreat { get; set; }
        /** @description Agent's marketing niche */
        @AuraEnabled
        public String marketingNiche { get; set; }
        /** @description Agent's bio to improve */
        @AuraEnabled
        public String bioToImprove { get; set; }
        /** @description Agent's tone */
        @AuraEnabled
        public String tone { get; set; }
        /** @description Agent's maximum length */
        @AuraEnabled
        public Integer maxLength { get; set; }
    }

    /**
     * @description Response wrapper for Agent Bio operations.
     */
    public class AgentBioResponse {
        @AuraEnabled
        /** @description Agent's bio text */
        public String bioText { get; set; }

        /**
         * @description Constructor for successful response.
         * @param bioText The generated bio text.
         */
        public AgentBioResponse(String bioText) {
            this.bioText = bioText;
        }
    }

    /**
     * @description Generates or improves an agent bio from an Employee Account record.
     *              Uses RI_AgentBioSelector to load the Account; builds request and calls the API.
     * @param recordId The Id of the Employee Account.
     * @param tone Desired tone (e.g., 'professional', 'friendly').
     * @param regenerate If true, ignores existing bio and generates from scratch.
     * @return AgentBioResponse The generated or improved bio response.
     */
    @AuraEnabled
    @SuppressWarnings('PMD.AvoidBooleanMethodParameters')
    public static AgentBioResponse generateBioFromAccount(String npn, String tone, Boolean regenerate) {
        try {
            if (String.isBlank(npn)) {
                RI_ExceptionUtils.throwAuraHandledException('National Producer Number is required.');
            }

            Account account = RI_AgentBioSelector.getEmployeeAccountForBio(npn);
            if (account == null) {
                RI_ExceptionUtils.throwAuraHandledException('Account not found or is not an Employee account.');
            }

            // AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, tone);

            // // If regenerate is true, clear bioToImprove to generate from scratch
            // if (regenerate == true) {
            //     request.bioToImprove = null;
            // }

            // for mimimal payload, keeping it simple
            RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload(npn);
            payload.regenerate = regenerate;
            payload.setTone(tone);

            // make request to Oracle for bio generation
            RI_OracleAgentBioResponseWrapper response = RI_OracleCalloutService.generateAgentBio(payload);
            String formattedBioText = RI_AgentBioRichTextFormatter.format(response.bio);
            return new AgentBioResponse(formattedBioText);
        } catch (Exception e) {
            if (e instanceof AuraHandledException) {
                throw e;
            } else {
                RI_ExceptionUtils.throwAuraHandledException(e.getMessage());
            }
        }
        return null;
    }

    /**
     * @description Generates or improves an agent bio based on the provided request.
     *              If bioToImprove is provided, improves the existing bio; otherwise generates a new one.
     * @param request The AgentBioRequest containing agent information
     * @return AgentBioResponse The generated or improved bio response
     */
    @AuraEnabled
    public static AgentBioResponse generateBio(AgentBioRequest request) {
        try {
            validateRequest(request);
            RI_AgentBioPayload payload = buildPayload(request);
            Logger.info('Payload: ' + JSON.serialize(payload));
            RI_AgentBioResponseWrapper response = RI_AgentBioCalloutService.generateBio(payload);
            validateResponse(response);
            String rawBioText = response.getBioText();
            String formattedBioText = RI_AgentBioRichTextFormatter.format(rawBioText);
            Logger.saveLog();
            return new AgentBioResponse(formattedBioText);
        } catch (Exception e) {
            handleGenerationException(e);
        }
        return null;
    }

    /**
     * @description Throws AuraHandledException with a user-facing message based on exception type.
     *              Rethrows AuraHandledException so validation errors are not double-wrapped.
     * @param e The exception to handle
     */
    private static void handleGenerationException(Exception e) {
        if (e instanceof AuraHandledException) {
            throw (AuraHandledException) e;
        }
        String message;
        if (e instanceof RI_AgentBioCalloutService.AgentBioException) {
            message = 'Agent Bio service error: ' + e.getMessage();
        } else if (e instanceof RI_AgentBioPayloadBuilder.PayloadValidationException) {
            message = 'Validation error: ' + e.getMessage();
        } else {
            message = 'Error generating agent bio: ' + e.getMessage();
        }
        RI_ExceptionUtils.throwAuraHandledException(message);
    }

    /**
     * @description Validates the API response; throws if null or invalid.
     * @param response The RI_AgentBioResponseWrapper to validate
     */
    private static void validateResponse(RI_AgentBioResponseWrapper response) {
        if (response == null) {
            RI_ExceptionUtils.throwAuraHandledException('Invalid response: No response from service');
        }
        if (!response.isValid()) {
            RI_ExceptionUtils.throwAuraHandledException('Invalid response: ' + response.getErrorMessage());
        }
    }

    /**
     * @description Validates the incoming request.
     * @param request The request to validate
     * @throws AuraHandledException If the request is null
     */
    private static void validateRequest(AgentBioRequest request) {
        if (request == null) {
            RI_ExceptionUtils.throwAuraHandledException('Request cannot be null');
        }
    }

    /**
     * @description Builds the payload from the request wrapper.
     * @param request The AgentBioRequest containing agent information
     * @return RI_AgentBioPayload The built payload
     */
    private static RI_AgentBioPayload buildPayload(AgentBioRequest request) {
        return new RI_AgentBioPayloadBuilder()
            .withFirstName(request.firstName)
            .withLastName(request.lastName)
            .withCity(request.city)
            .withState(request.state)
            .withExperienceYears(request.experienceYears)
            .withSpecializations(request.specializations)
            .withLicensedStates(request.licensedStates)
            .withAgencyName(request.agencyName)
            .withCertifications(request.certifications)
            .withCommunityInvolvement(request.communityInvolvement)
            .withApproach(request.approach)
            .withTargetMarket(request.targetMarket)
            .withLeadGenerationStrategy(request.leadGenerationStrategy)
            .withWhatMakesYouGreat(request.whatMakesYouGreat)
            .withMarketingNiche(request.marketingNiche)
            .withBioToImprove(request.bioToImprove)
            .withTone(request.tone)
            .withMaxLength(DEFAULT_MAX_LENGTH)
            .buildWithValidation();
    }
}
