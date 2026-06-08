/**
 * @description Builds the JSON request body for the Athena cross-sell recommendations API from Account (and optionally Policy) data.
 *              Maps person (name, email, phone, DOB), address (from Account shipping), and currentProducts (from active policies).
 * @group Athena
 * @author Sumee
 * @last modified on  : 06-04-2026
 * @last modified by  : Ranjan Koirala
 */
public with sharing class RI_AthenaRecommendationRequestBuilder {
    /** Maps Salesforce VRNA__Policy__c.VRNA__Policy_Type__c to Athena API product names. */
    private static final Map<String, String> POLICY_TYPE_TO_PRODUCT = new Map<String, String>{
        'Personal Auto' => 'auto',
        'Homeowners' => 'home',
        'Renters' => 'renters',
        'Umbrella' => 'umbrella',
        'Personal Umbrella' => 'umbrella',
        'Life' => 'life',
        'Flood' => 'flood',
        'Accident' => 'accident',
        'Animal Liability' => 'animal_liability',
        'Condominium' => 'condominium',
        'Dwelling Fire' => 'dwelling_fire',
        'Earthquake' => 'earthquake',
        'Excess Flood' => 'excess_flood',
        'Excess Liability' => 'excess_liability',
        'Fine Arts' => 'fine_arts',
        'Glass' => 'glass',
        'Golf Cart' => 'golf_cart',
        'Home Protection' => 'home_protection',
        'Hurricane' => 'hurricane',
        'Identity Theft' => 'identity_theft',
        'Installation / Builders Risk' => 'installation_builders_risk',
        'Manufactured Homes' => 'manufactured_homes',
        'Mobile Homeowners' => 'mobile_homeowners',
        'Motorcycle' => 'motorcycle',
        'Personal & Premises Liability' => 'personal_premises_liability',
        'Personal Cyber Liability' => 'personal_cyber_liability',
        'Personal Inland Marine' => 'personal_inland_marine',
        'Personal Liability' => 'personal_liability',
        'Personal Package' => 'personal_package',
        'Pet Insurance' => 'pet_insurance',
        'Recreational Vehicles' => 'recreational_vehicles',
        'Roadside Assistance' => 'roadside_assistance',
        'Scheduled Property' => 'scheduled_property',
        'Small Farm/Ranch' => 'small_farm_ranch',
        'Surety' => 'surety',
        'Travel' => 'travel',
        'Valuable Papers' => 'valuable_papers',
        'Watercraft' => 'watercraft',
        'Wind Policies' => 'wind_policies',
        'Yacht' => 'yacht'
    };

    /**
     * @description Builds the request payload for the Athena recommendations API from an account.
     * @param accountId The Account Id (required).
     * @return JSON string suitable for RI_AthenaRecommendationService.getRecommendations().
     */
    public static String build(Id accountId) {
        return build(accountId, null, null);
    }

    /**
     * @description Builds the request payload for the Athena recommendations API from an account and optional policy context.
     * @param accountId The Account Id (required).
     * @param policyId Optional Policy Id; when provided, customerId and policyId are included in the payload.
     * @return JSON string suitable for RI_AthenaRecommendationService.getRecommendations().
     */
    public static String build(Id accountId, Id policyId) {
        return build(accountId, policyId, null);
    }

    /**
     * @description Builds the request payload for the Athena recommendations API from an account and optional policy context.
     * @param accountId The Account Id (required).
     * @param policyId Optional Policy Id; when provided, customerId and policyId are included in the payload.
     * @param source Athena cross-sell source: policy (cache-only Fenris), newBusiness or blank string (live Fenris). When null, defaults to policy.
     * @return JSON string suitable for RI_AthenaRecommendationService.getRecommendations().
     */
    public static String build(Id accountId, Id policyId, String source) {
        if (accountId == null) {
            throw new AuraHandledException('Account Id is required to build Athena recommendation request.');
        }
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new AuraHandledException('Insufficient permissions to access Account.');
        }

        List<Account> accounts = [
            SELECT
                Id,
                Name,
                VRNA__First_Name__c,
                VRNA__Last_Name__c,
                VRNA__Email__c,
                Phone,
                VRNA__Birthdate__c,
                ShippingStreet,
                ShippingCity,
                ShippingStateCode,
                ShippingPostalCode
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];
        if (accounts.isEmpty()) {
            throw new AuraHandledException(
                'Account not found. Make sure you are on an Account record page, or use Policy context so the account is resolved from the policy.'
            );
        }
        Account acc = accounts[0];

        Map<String, Object> person = new Map<String, Object>();
        person.put('firstName', nullToEmpty(acc.VRNA__First_Name__c));
        person.put('lastName', nullToEmpty(acc.VRNA__Last_Name__c));
        person.put('email', nullToEmpty(acc.VRNA__Email__c));
        person.put('phone', nullToEmpty(acc.Phone));
        if (acc.VRNA__Birthdate__c != null) {
            person.put('dateOfBirth', acc.VRNA__Birthdate__c.format());
        }

        Map<String, Object> address = new Map<String, Object>();
        address.put('addressLine1', nullToEmpty(acc.ShippingStreet));
        address.put('city', nullToEmpty(acc.ShippingCity));
        address.put('state', nullToEmpty(acc.ShippingStateCode));
        address.put('zipCode', nullToEmpty(acc.ShippingPostalCode));

        List<String> currentProducts = getCurrentProducts(accountId);

        Map<String, Object> payload = new Map<String, Object>();
        payload.put('person', person);
        payload.put('address', address);
        payload.put('currentProducts', currentProducts);
        String resolvedSource = source == null ? 'policy' : source;
        payload.put('source', resolvedSource);
        if (String.isNotBlank(acc.Id)) {
            payload.put('customerId', acc.Id);
        }
        if (policyId != null && String.isNotBlank(String.valueOf(policyId))) {
            payload.put('policyId', String.valueOf(policyId));
        }

        return JSON.serialize(payload);
    }

    /**
     * @description Returns true if the account has at least one Commercial Lines (CL) policy.
     *              Used by the controller to hide recommendations entirely for CL accounts.
     * @param accountId The Account Id to look up policies for.
     * @return True if any policy on the account is CL (Department = Commercial or RecordType indicates CL).
     */
    public static Boolean accountHasAnyCLPolicy(Id accountId) {
        if (accountId == null || !Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return false;
        }
        List<VRNA__Policy__c> policies = RI_PolicySelector.getPoliciesByAccountId(accountId);
        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Department__c == 'Commercial') {
                return true;
            }
            if (policy.RecordType != null && String.isNotBlank(policy.RecordType.DeveloperName)) {
                String rt = policy.RecordType.DeveloperName;
                if (rt.contains('CL') || (rt.contains('P_C') && !rt.contains('PL'))) {
                    return true;
                }
            }
        }
        return false;
    }

    /**
     * @description Returns a list of product names (e.g. auto, home) for the account's active policies.
     *              Used by the controller to skip the API call when empty (e.g. commercial-only accounts).
     * @param accountId The Account Id to look up policies for.
     * @return List of Athena product name strings; may be empty if no mappable policy types exist.
     */
    public static List<String> getCurrentProductsForAccount(Id accountId) {
        return getCurrentProducts(accountId);
    }

    /**
     * @description Returns a list of product names (strings) representing active policies for the given account.
     * @param accountId The Account Id to query policies for.
     * @return List of Athena product name strings (e.g. auto, home, umbrella).
     */
    private static List<String> getCurrentProducts(Id accountId) {
        List<String> products = new List<String>();

        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return products;
        }

        // Query policies
        List<VRNA__Policy__c> policies = RI_PolicySelector.getPoliciesByAccountId(accountId);

        Set<String> productSet = new Set<String>(); // To avoid duplicates

        for (VRNA__Policy__c policy : policies) {
            String product = POLICY_TYPE_TO_PRODUCT.get(policy.VRNA__Policy_Type__c);

            if (String.isNotBlank(product) && !productSet.contains(product)) {
                productSet.add(product);
                products.add(product);
            }
        }

        return products;
    }

    private static String nullToEmpty(String s) {
        return s != null ? s : '';
    }
}
