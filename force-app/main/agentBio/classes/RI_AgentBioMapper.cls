/**
 * @description Maps Employee Account records to AgentBioRequest for the Agent Bio API.
 *              Handles parsing of multi-select, long text, and licensed-state fields.
 * @author Ranjan Koirala
 */
public with sharing class RI_AgentBioMapper {
    /**
     * @description Converts an Employee Account to an AgentBioRequest.
     * @param account The Employee Account from the selector.
     * @param tone The desired tone to set on the request.
     * @return RI_AgentBioController.AgentBioRequest The populated request.
     */
    public static RI_AgentBioController.AgentBioRequest toAgentBioRequest(Account account, String tone) {
        RI_AgentBioController.AgentBioRequest req = new RI_AgentBioController.AgentBioRequest();
        req.firstName = account.VRNA__First_Name__c;
        req.lastName = account.VRNA__Last_Name__c;

        // req.city = account.Residence_Address__City__s;
        // req.state = account.Residence_Address__StateCode__s;
        // req.agencyName = account.Agency__c;
        // req.experienceYears = toIntegerOrNull(account.Years_In_Industry__c);
        // req.specializations = parseMultiSelect(account.Allowed_LOBs__c);
        // req.licensedStates = parseLicensedStates(
        //     account.VRNA__License_States__c,
        //     account.License_outside_your_resident_state__c
        // );

        req.licensedStates = new List<String>{ account.VRNA__License_State__c };
        req.certifications = parseLongTextList(account.Certifications__c);
        req.communityInvolvement = account.Community_Involvement__c;
        req.approach = account.Approach__c;
        req.targetMarket = account.Target_Market__c;
        req.leadGenerationStrategy = account.Lead_Generation_Strategy__c;
        req.whatMakesYouGreat = account.What_Makes_You_a_Great_Insurance_Agent__c;
        req.marketingNiche = account.Marketing_Niche__c;
        req.bioToImprove = nullIfBlank(account.Agent_Bio__c);
        req.tone = tone;
        return req;
    }

    // private static Integer toIntegerOrNull(Decimal d) {
    //     return d == null ? null : d.intValue();
    // }

    private static String nullIfBlank(String s) {
        return String.isBlank(s) ? null : s;
    }

    // private static List<String> parseMultiSelect(String value) {
    //     return splitAndTrim(value, ';');
    // }

    // private static List<String> parseLicensedStates(String state, String value) {
    //     if (String.isBlank(value) || isNa(value)) {
    //         return null;
    //     }
    //     List<String> states = splitAndTrim(value, '[,;]');
    //     states.add(state);
    //     return states;
    // }

    private static Boolean isNa(String value) {
        return 'NA'.equalsIgnoreCase(value) || 'N/A'.equalsIgnoreCase(value);
    }

    private static List<String> parseLongTextList(String value) {
        return splitAndTrim(value, '[\n;]');
    }

    private static List<String> splitAndTrim(String value, String regex) {
        if (String.isBlank(value)) {
            return null;
        }
        List<String> result = new List<String>();
        for (String s : value.split(regex)) {
            String t = s.trim();
            if (String.isNotBlank(t)) {
                result.add(t);
            }
        }
        return result.isEmpty() ? null : result;
    }
}
