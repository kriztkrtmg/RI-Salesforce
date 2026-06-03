/**
 * @description Permissive pre-deserialize sanitizer for the CAP `POST /api/v2/cap`
 *              envelope. Apex `JSON.deserialize(json, type)` rejects unknown fields
 *              with the unhelpful "Apex Type unsupported in JSON: Object" error when
 *              the unknown field carries an object value, and there is no toggle to
 *              make it permissive. This class pre-parses the body to an untyped Map,
 *              walks the structure, and drops keys not declared on the target DTO
 *              tree. The cleaned Map is then re-serialized and fed to typed
 *              deserialize.
 *
 *              Dropped keys are collected as a `List<String>` of dotted paths
 *              (e.g. `policies[0].vehicles[1].garagingAddress`) so the REST layer
 *              can surface them as response warnings.
 *
 *              Free-form `Map<String, Object>` slots (today: `underwriting`) are
 *              passed through untouched.
 */
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_CapJsonSanitizer {
    // ------- Sanitizer result -------

    public class SanitizationResult {
        public Map<String, Object> cleaned;
        public List<String> droppedFields = new List<String>();
    }

    // ------- Shape registry -------
    //
    // ALLOWED: shapeName -> set of accepted top-level keys for that shape.
    // NESTED:  shapeName -> map of key -> child shape (object-valued nested DTO).
    // LIST_OF: shapeName -> map of key -> element shape (list-of-DTO).
    //
    // Unknown shapes are pass-through (no sanitization). Any key listed in
    // ALLOWED but not in NESTED/LIST_OF is treated as a scalar (or untyped
    // pass-through, for `underwriting`).

    private static final Map<String, Set<String>> ALLOWED = new Map<String, Set<String>>();
    private static final Map<String, Map<String, String>> NESTED = new Map<String, Map<String, String>>();
    private static final Map<String, Map<String, String>> LIST_OF = new Map<String, Map<String, String>>();

    static {
        // envelope (RI_CapDTO)
        shape(
            'envelope',
            new Set<String>{ 'submission', 'account', 'business', 'contacts', 'policies', 'underwriting' }
        );
        nest('envelope', 'submission', 'submission');
        nest('envelope', 'account', 'account');
        nest('envelope', 'business', 'business');
        listOf('envelope', 'contacts', 'contact');
        listOf('envelope', 'policies', 'policy');
        // 'underwriting' is free-form Map<String,Object> — pass through.

        // submission (RI_CapDTO.Submission)
        shape(
            'submission',
            new Set<String>{
                'source',
                'agentCode',
                'channel',
                'submittedAt',
                'remarks',
                'callbackUrl',
                'submissionId',
                'xSubmissionId'
            }
        );

        // account (RI_CapDTO.AccountDTO)
        shape(
            'account',
            new Set<String>{
                'accountId',
                'type',
                'firstName',
                'middleName',
                'lastName',
                'email',
                'phone',
                'mobilePhone',
                'dateOfBirth',
                'agency',
                'branch',
                'referralSource',
                'status',
                'paymentPreference',
                'mailingAddress',
                'physicalAddress',
                'billingAddress'
            }
        );
        nest('account', 'mailingAddress', 'address');
        nest('account', 'physicalAddress', 'address');
        nest('account', 'billingAddress', 'address');

        // business (RI_CapDTO.BusinessDTO)
        shape(
            'business',
            new Set<String>{
                'legalName',
                'dba',
                'entityType',
                'fein',
                'yearsInBusiness',
                'annualRevenue',
                'fullTimeEmployees',
                'partTimeEmployees',
                'industryCode',
                'industryDescription',
                'website',
                'primaryAddress',
                'squareFootage',
                'operationsDescription',
                'priorLosses5yr',
                'dotNumber',
                'mcNumber',
                'operationType',
                'radiusOfOperation',
                'annualMileage',
                'hazmtCertified',
                'numPowerUnits',
                'numTrailers'
            }
        );
        nest('business', 'primaryAddress', 'address');

        // contact (RI_CapDTO.ContactDTO)
        shape(
            'contact',
            new Set<String>{
                'contactId',
                'firstName',
                'middleName',
                'lastName',
                'email',
                'isPrimary',
                'role',
                'phone',
                'mobilePhone',
                'dateOfBirth',
                'gender',
                'maritalStatus',
                'occupation',
                'consent',
                'mailingAddress'
            }
        );
        nest('contact', 'consent', 'consent');
        nest('contact', 'mailingAddress', 'address');

        // consent (RI_CapDTO.Consent)
        shape('consent', new Set<String>{ 'allowTexting', 'allowEmail', 'allowVoice' });

        // address (RI_CapDTO.Address)
        shape(
            'address',
            new Set<String>{
                'street',
                'city',
                'state',
                'postalCode',
                'country',
                'county',
                'sameAsMailing',
                'sameAsAccount',
                'sameAsRiskAddress'
            }
        );

        // policy (RI_CapPolicyDTO.PolicyDTO)
        shape(
            'policy',
            new Set<String>{
                'policyId',
                'xPolicyId',
                'lineOfBusiness',
                'department',
                'effectiveDate',
                'expirationDate',
                'recordType',
                'isActive',
                'riskAddress',
                'carrier',
                'premium',
                'billing',
                'policyNumber',
                'status',
                'term',
                'boundDate',
                'remarks',
                'flags',
                'cancellationDate',
                'cancellationReason',
                'agency',
                'branch',
                'paymentType',
                'policyIssuingState',
                'limitCategory',
                'oldProducer',
                'agencyCode',
                'house',
                'primaryProducer',
                'subProducer',
                'customerServiceRep',
                'billingCompany',
                'issuingCarrier',
                'accountManager',
                'priorExpiredPolicy',
                'supersededBy',
                'drivers',
                'vehicles',
                'property',
                'locations',
                'beneficiaries',
                'additionalInsureds',
                'classificationCodes',
                'coverages'
            }
        );
        nest('policy', 'riskAddress', 'address');
        nest('policy', 'carrier', 'carrier');
        nest('policy', 'premium', 'premium');
        nest('policy', 'billing', 'billing');
        nest('policy', 'flags', 'flags');
        nest('policy', 'property', 'property');
        nest('policy', 'primaryProducer', 'userRef');
        nest('policy', 'customerServiceRep', 'userRef');
        nest('policy', 'accountManager', 'userRef');
        nest('policy', 'subProducer', 'accountRef');
        nest('policy', 'billingCompany', 'accountRef');
        nest('policy', 'issuingCarrier', 'carrierRef');
        nest('policy', 'priorExpiredPolicy', 'policyRef');
        nest('policy', 'supersededBy', 'policyRef');
        listOf('policy', 'drivers', 'driver');
        listOf('policy', 'vehicles', 'vehicle');
        listOf('policy', 'locations', 'location');
        listOf('policy', 'beneficiaries', 'beneficiary');
        listOf('policy', 'additionalInsureds', 'additionalInsured');
        listOf('policy', 'classificationCodes', 'classificationCode');
        listOf('policy', 'coverages', 'coverage');

        // carrier (RI_CapPolicyDTO.Carrier)
        shape('carrier', new Set<String>{ 'name', 'code', 'quoteNumber' });

        // premium (RI_CapPolicyDTO.Premium)
        // Wire is `currency`; normalizeReservedKeys downstream rewrites to `currencyIso` — accept both.
        shape('premium', new Set<String>{ 'annual', 'currency', 'currencyIso', 'target', 'initialAmountCollected' });

        // billing (RI_CapPolicyDTO.Billing)
        shape('billing', new Set<String>{ 'frequency', 'type', 'payMode', 'paymentMethod' });

        // flags (RI_CapPolicyDTO.Flags)
        shape(
            'flags',
            new Set<String>{
                'isNewBusiness',
                'isCCV',
                'billedViaBroker',
                'isHouse',
                'postBindInspectionRequired',
                'offered300kPersonalLiability',
                'insuredPreferredLowerLiabilityLimit'
            }
        );

        // driver (RI_CapPolicyDTO.Driver)
        shape(
            'driver',
            new Set<String>{
                'driverId',
                'firstName',
                'middleName',
                'lastName',
                'dateOfBirth',
                'licenseNumber',
                'licenseState',
                'licenseClass',
                'isPrimary',
                'relationship',
                'gender',
                'maritalStatus',
                'licenseStatus',
                'firstLicensedDate',
                'yearsExperience',
                'occupation',
                'industry',
                'mvrStatus'
            }
        );

        // vehicle (RI_CapPolicyDTO.Vehicle)
        shape(
            'vehicle',
            new Set<String>{
                'vehicleId',
                'vin',
                'year',
                'make',
                'model',
                'usage',
                'ownershipType',
                'primaryDriverRef',
                'bodyType',
                'color',
                'vehicleType',
                'fuelType',
                'driveSystem',
                'annualMileage',
                'commuteOneWayMiles',
                'registeredState',
                'purchaseDate',
                'costNew',
                'insuredValue',
                'gvwr',
                'vehicleClass',
                'radiusOfOperation',
                'features',
                'garageAddress'
            }
        );
        nest('vehicle', 'features', 'vehicleFeatures');
        nest('vehicle', 'garageAddress', 'address');

        // vehicleFeatures (RI_CapPolicyDTO.VehicleFeatures)
        shape('vehicleFeatures', new Set<String>{ 'antiLockBrakes', 'antiTheft', 'multiVehicleDiscount' });

        // property (RI_CapPolicyDTO.Property)
        // Wire is `use`; normalizeReservedKeys downstream rewrites to `use_x` — accept both.
        shape(
            'property',
            new Set<String>{
                'address',
                'dwellingType',
                'occupancy',
                'use',
                'use_x',
                'yearBuilt',
                'squareFeet',
                'valuation',
                'constructionType',
                'constructionStyle',
                'buildingQuality',
                'condition',
                'bedrooms',
                'fullBaths',
                'halfBaths',
                'roofMaterial',
                'exteriorWall',
                'basement',
                'hvac',
                'electrical',
                'security',
                'fireProtection',
                'exposures',
                'mortgagee'
            }
        );
        nest('property', 'address', 'address');
        nest('property', 'valuation', 'propertyValuation');
        nest('property', 'basement', 'propertyBasement');
        nest('property', 'hvac', 'propertyHvac');
        nest('property', 'electrical', 'propertyElectrical');
        nest('property', 'security', 'propertySecurity');
        nest('property', 'fireProtection', 'propertyFireProtection');
        nest('property', 'exposures', 'propertyExposures');
        nest('property', 'mortgagee', 'mortgagee');

        shape(
            'propertyValuation',
            new Set<String>{ 'replacementCost', 'purchasePrice', 'purchaseDate', 'assessedMarketValue' }
        );
        shape('propertyBasement', new Set<String>{ 'present', 'type' });
        shape('propertyHvac', new Set<String>{ 'airConditioning' });
        shape('propertyElectrical', new Set<String>{ 'updated', 'updateYear' });
        shape('propertySecurity', new Set<String>{ 'burglarAlarm', 'doorLocks' });
        shape('propertyFireProtection', new Set<String>{ 'distanceToHydrantFt', 'distanceToStationMiles' });
        shape('propertyExposures', new Set<String>{ 'businessOnPremises', 'animals' });

        shape('mortgagee', new Set<String>{ 'name', 'loanNumber', 'address' });
        nest('mortgagee', 'address', 'address');

        // location (RI_CapPolicyDTO.Location)
        shape(
            'location',
            new Set<String>{
                'locationId',
                'address',
                'isPrimary',
                'buildingOwnership',
                'yearBuilt',
                'squareFeet',
                'constructionType',
                'occupancyType',
                'buildingLimit',
                'businessPersonalPropertyLimit',
                'roofYear',
                'sprinklerSystem',
                'alarmSystem'
            }
        );
        nest('location', 'address', 'address');

        // beneficiary (RI_CapPolicyDTO.Beneficiary)
        shape(
            'beneficiary',
            new Set<String>{
                'beneficiaryId',
                'firstName',
                'middleName',
                'lastName',
                'relationship',
                'percentage',
                'type',
                'dateOfBirth',
                'ssn'
            }
        );

        // classificationCode (RI_CapPolicyDTO.ClassificationCode)
        shape('classificationCode', new Set<String>{ 'code', 'description', 'payroll', 'rate' });

        // additionalInsured (RI_CapPolicyDTO.AdditionalInsured)
        shape('additionalInsured', new Set<String>{ 'name', 'address' });
        nest('additionalInsured', 'address', 'address');

        // coverage (RI_CapPolicyDTO.Coverage)
        // Wire is `limit`; normalizeReservedKeys downstream rewrites to `limit_x` — accept both.
        shape(
            'coverage',
            new Set<String>{
                'coverageId',
                'type',
                'coverageCode',
                'perPersonLimit',
                'perOccurrenceLimit',
                'aggregateLimit',
                'limit',
                'limit_x',
                'deductible',
                'deductibleType',
                'faceAmount',
                'dailyLimit',
                'perDisablementLimit',
                'maxDays',
                'appliesTo',
                'waitingPeriodDays',
                'percentOfA',
                'perAccidentLimit',
                'perEmployeeLimit',
                'policyLimit',
                'valuationMethod'
            }
        );

        // Lookup refs (RI_PolicyReadDTO.*Ref) — bare-string forms are normalized to objects
        // by RI_CapPolicyDTO.normalizeLookupRefs upstream, but accept the full object form here.
        shape(
            'userRef',
            new Set<String>{ 'username', 'fullName', 'email', 'phone', 'eightByEightAgentId', 'isActive' }
        );
        shape('accountRef', new Set<String>{ 'accountId', 'name' });
        shape('carrierRef', new Set<String>{ 'code', 'name' });
        shape('policyRef', new Set<String>{ 'policyId', 'policyNumber' });
    }

    // ------- Registration helpers -------

    private static void shape(String name, Set<String> fields) {
        ALLOWED.put(name, fields);
    }
    private static void nest(String parent, String key, String childShape) {
        Map<String, String> m = NESTED.get(parent);
        if (m == null) {
            m = new Map<String, String>();
            NESTED.put(parent, m);
        }
        m.put(key, childShape);
    }
    private static void listOf(String parent, String key, String elementShape) {
        Map<String, String> m = LIST_OF.get(parent);
        if (m == null) {
            m = new Map<String, String>();
            LIST_OF.put(parent, m);
        }
        m.put(key, elementShape);
    }

    // ------- Public entry point -------

    /**
     * @description Walks an untyped envelope Map and produces a cleaned copy with
     *              unknown keys removed at every known nesting level. Free-form
     *              slots (Map<String,Object>) are passed through untouched.
     */
    public static SanitizationResult sanitize(Map<String, Object> input) {
        SanitizationResult res = new SanitizationResult();
        if (input == null) {
            return res;
        }
        res.cleaned = walk(input, 'envelope', '', res.droppedFields);
        return res;
    }

    // ------- Recursive walker -------

    private static Map<String, Object> walk(
        Map<String, Object> input,
        String shape,
        String pathPrefix,
        List<String> dropped
    ) {
        if (input == null) {
            return null;
        }
        Set<String> allowed = ALLOWED.get(shape);
        if (allowed == null) {
            return input; // unknown shape — pass through unchanged
        }
        Map<String, String> nestedMap = NESTED.get(shape);
        Map<String, String> listMap = LIST_OF.get(shape);

        Map<String, Object> out = new Map<String, Object>();
        for (String key : input.keySet()) {
            if (!allowed.contains(key)) {
                dropped.add(pathPrefix + key);
                continue;
            }
            Object val = input.get(key);
            String childShape = nestedMap != null ? nestedMap.get(key) : null;
            String elementShape = listMap != null ? listMap.get(key) : null;

            if (childShape != null && val instanceof Map<String, Object>) {
                out.put(key, walk((Map<String, Object>) val, childShape, pathPrefix + key + '.', dropped));
            } else if (elementShape != null && val instanceof List<Object>) {
                List<Object> outList = new List<Object>();
                Integer i = 0;
                for (Object item : (List<Object>) val) {
                    if (item instanceof Map<String, Object>) {
                        outList.add(
                            walk((Map<String, Object>) item, elementShape, pathPrefix + key + '[' + i + '].', dropped)
                        );
                    } else {
                        outList.add(item);
                    }
                    i++;
                }
                out.put(key, outList);
            } else {
                out.put(key, val);
            }
        }
        return out;
    }
}
