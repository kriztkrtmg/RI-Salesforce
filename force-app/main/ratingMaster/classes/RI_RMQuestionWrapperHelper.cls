/**
 * Cloned from RI_QuestionWrapperHelper for ratingMaster independence.
 * Input type translation, percentage/date/integer overrides, min/max values.
 */
public class RI_RMQuestionWrapperHelper {
    public static final Set<String> QUESTION_IDS_FOR_PERCENTAGE_OVERRIDE = new Set<String>{
        RI_QIDs.QUESTION_ID_OTHER_STRUCTURES_LIMIT,
        RI_QIDs.QUESTION_ID_PERSONAL_PROPERTY_LIMIT,
        RI_QIDs.QUESTION_ID_LOSS_OF_USE_LIMIT
    };

    public static final Set<String> QUESTION_IDS_FOR_INTEGER_OVERRIDE = new Set<String>{
        RI_QIDs.QUESTION_ID_VEHICLE_USED_WEEKS_PER_MONTH
    };

    public static final Set<String> QUESTION_IDS_FOR_DATE_OVERRIDE = new Set<String>{
        RI_QIDs.QUESTION_ID_PRIOR_POLICY_EXPIRATION,
        RI_QIDs.QUESTION_ID_AUTO_PRIOR_POLICY_EXPIRATON,
        RI_QIDs.QUESTION_ID_INSURED_DATE_OF_BIRTH,
        RI_QIDs.QUESTION_ID_AUTO_INSURED_DATE_OF_BIRTH,
        RI_QIDs.QUESTION_ID_DRIVER_BIRTHDATE
    };

    public static Map<String, Integer> minValuesByQuestionIds = new Map<String, Integer>{
        RI_QIDs.QUESTION_ID_OTHER_STRUCTURES_LIMIT => 10,
        RI_QIDs.QUESTION_ID_PERSONAL_PROPERTY_LIMIT => 10,
        RI_QIDs.QUESTION_ID_LOSS_OF_USE_LIMIT => 10,
        RI_QIDs.QUESTION_ID_NUMBER_OF_OCCUPANTS => 1
    };

    public static Map<String, Integer> maxValuesByQuestionIds = new Map<String, Integer>{
        RI_QIDs.QUESTION_ID_OTHER_STRUCTURES_LIMIT => 100,
        RI_QIDs.QUESTION_ID_PERSONAL_PROPERTY_LIMIT => 100,
        RI_QIDs.QUESTION_ID_LOSS_OF_USE_LIMIT => 100
    };

    public static Map<String, Date> maxDatesByQuestionIds = new Map<String, Date>{
        RI_QIDs.QUESTION_ID_PRIOR_POLICY_EXPIRATION => Date.today().addDays(60),
        RI_QIDs.QUESTION_ID_AUTO_PRIOR_POLICY_EXPIRATON => Date.today().addDays(60),
        RI_QIDs.QUESTION_ID_INSURED_DATE_OF_BIRTH => Date.today().addYears(-18),
        RI_QIDs.QUESTION_ID_AUTO_INSURED_DATE_OF_BIRTH => Date.today().addYears(-18),
        RI_QIDs.QUESTION_ID_DRIVER_BIRTHDATE => Date.today().addYears(-14)
    };

    public static String translateInputType(String inputType) {
        return INPUT_TYPE_TO_SF_TYPE.containsKey(inputType)
            ? INPUT_TYPE_TO_SF_TYPE.get(inputType)
            : inputType.toLowercase();
    }

    // Question category enum → Quote_Field_Definition__mdt.Category__c display grouping.
    // Owned here so ratingMaster has no runtime dependency on questionApi.
    public static final Map<String, String> CATEGORY_TO_DISPLAY_GROUPING = new Map<String, String>{
        'SAGE_DRIVER' => 'Driver',
        'SAGE_VEHICLE' => 'Vehicle',
        'SAGE_PARTY' => 'Parties',
        'SAGE_ADDITIONAL' => 'Additional Information',
        'SAGE_ENDORSEMENTS_HOME' => 'Endorsements',
        'SAGE_PROPERTY_INFORMATION_HOME' => 'Property Information',
        'SAGE_DWELLING_INFORMATION_HOME' => 'Dwelling Information',
        'SAGE_ADDITIONAL_INFO_HOME' => 'Additional Information',
        'SAGE_DISCOUNTS_CREDITS_HOME' => 'Discounts/Credits',
        'SAGE_COVERAGE_HOME' => 'Coverage',
        'SAGE_COVERAGE' => 'Coverage',
        'SAGE_PARTY_HOME' => 'Parties'
    };

    public static final Map<String, String> INPUT_TYPE_TO_SF_TYPE = new Map<String, String>{
        'SELECT_BAR' => 'list',
        'SEARCHABLE_LIST' => 'list',
        'SELECT' => 'list',
        'INNER_FORM_INPUT' => 'form',
        'NUMBER' => 'integer',
        'RADIO' => 'boolean',
        'SINGLE_SELECT' => 'list',
        'PROPERCASE' => 'text',
        'SSN' => 'text',
        'TEL' => 'phone',
        'WHOLE_NUMBER' => 'integer',
        'MULTI_SELECT_CARDS' => 'list',
        'CHECKBOX' => 'boolean',
        'FEIN' => 'text',
        'MULTI_SELECT' => 'list',
        'MINI_RADIO' => 'boolean',
        'ASYNC_SEARCHABLE_LIST' => 'list',
        'TAB_SELECT' => 'list',
        'TILE_SELECT' => 'list',
        'TEXTAREA' => 'text',
        'TIME' => 'time',
        'YEAR' => 'year',
        'ZIP' => 'text',
        'NUMERIC' => 'integer',
        'TABULAR_FORM_INPUT' => 'form',
        'CONTINUOUS_SELECT_BAR' => 'list',
        'TOGGLE_SWITCH' => 'boolean',
        'LOOKUP_FORM_INPUT' => 'form'
    };
}