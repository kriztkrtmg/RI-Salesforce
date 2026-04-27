/**
 * @description Reads Carrier_Credential_Schema__mdt and validates incoming
 *              credential field sets against the carrier's declared schema.
 *              Unknown keys are rejected; missing required keys are rejected.
 * @group CredentialManagement
 */
public with sharing class RI_CCM_SchemaResolver {
    private static Map<String, CarrierSchema> schemaCache;

    public class CarrierSchema {
        public String carrierCode;
        public String lineCategory;
        public String verifierClass;
        public String privateMapperKey;
        public Boolean isActive;
        public List<FieldSpec> fields;

        public CarrierSchema() {
            this.fields = new List<FieldSpec>();
        }
    }

    public class FieldSpec {
        public String key;
        public String label;
        public Boolean required;
        public Boolean isSecret;
    }

    public class SchemaValidationException extends Exception {
    }

    /**
     * @description Returns the schema for a carrier, or null if none is configured.
     */
    public static CarrierSchema getSchema(String carrierCode) {
        if (String.isBlank(carrierCode)) {
            return null;
        }
        return loadCache().get(carrierCode);
    }

    /**
     * @description Validates an incoming set of credential fields against the
     *              carrier's schema. Throws SchemaValidationException on:
     *                - unknown carrier
     *                - inactive carrier
     *                - unknown field key
     *                - missing required field
     *                - blank value for a required field
     *
     *              Also back-fills isSecret on each field from the schema, so
     *              callers cannot claim a secret field is non-secret.
     */
    public static void validateAndDecorate(String carrierCode, List<RI_CCM_CredentialDTO.Field> fields) {
        CarrierSchema schema = getSchema(carrierCode);
        if (schema == null) {
            throw new SchemaValidationException('Unknown carrier: ' + carrierCode);
        }
        if (!schema.isActive) {
            throw new SchemaValidationException('Carrier is not active for new credentials: ' + carrierCode);
        }

        Map<String, FieldSpec> specsByKey = new Map<String, FieldSpec>();
        for (FieldSpec spec : schema.fields) {
            specsByKey.put(spec.key, spec);
        }

        Set<String> providedKeys = new Set<String>();
        if (fields != null) {
            for (RI_CCM_CredentialDTO.Field f : fields) {
                if (f == null || String.isBlank(f.key)) {
                    throw new SchemaValidationException('Credential field missing key.');
                }
                FieldSpec spec = specsByKey.get(f.key);
                if (spec == null) {
                    throw new SchemaValidationException(
                        'Unknown credential field "' + f.key + '" for carrier ' + carrierCode
                    );
                }
                if (spec.required && String.isBlank(f.value)) {
                    throw new SchemaValidationException(
                        'Required field "' + f.key + '" is blank for carrier ' + carrierCode
                    );
                }
                f.isSecret = spec.isSecret;
                providedKeys.add(f.key);
            }
        }

        for (FieldSpec spec : schema.fields) {
            if (spec.required && !providedKeys.contains(spec.key)) {
                throw new SchemaValidationException(
                    'Missing required field "' + spec.key + '" for carrier ' + carrierCode
                );
            }
        }
    }

    private static Map<String, CarrierSchema> loadCache() {
        if (schemaCache != null) {
            return schemaCache;
        }
        schemaCache = new Map<String, CarrierSchema>();
        for (Carrier_Credential_Schema__mdt mdt : Carrier_Credential_Schema__mdt.getAll().values()) {
            CarrierSchema schema = new CarrierSchema();
            schema.carrierCode = mdt.Carrier_Code__c;
            schema.lineCategory = mdt.Line_Category__c;
            schema.verifierClass = mdt.Verifier_Class__c;
            schema.privateMapperKey = mdt.Private_Mapper_Key__c;
            schema.isActive = mdt.Is_Active__c;
            schema.fields = parseFieldSchema(mdt.Field_Schema_JSON__c);
            if (String.isNotBlank(schema.carrierCode)) {
                schemaCache.put(schema.carrierCode, schema);
            }
        }
        return schemaCache;
    }

    private static List<FieldSpec> parseFieldSchema(String jsonText) {
        List<FieldSpec> result = new List<FieldSpec>();
        if (String.isBlank(jsonText)) {
            return result;
        }
        try {
            List<Object> raw = (List<Object>) JSON.deserializeUntyped(jsonText);
            for (Object item : raw) {
                Map<String, Object> row = (Map<String, Object>) item;
                FieldSpec spec = new FieldSpec();
                spec.key = (String) row.get('key');
                spec.label = (String) row.get('label');
                spec.required = row.get('required') == null ? false : (Boolean) row.get('required');
                spec.isSecret = row.get('isSecret') == null ? false : (Boolean) row.get('isSecret');
                if (String.isNotBlank(spec.key)) {
                    result.add(spec);
                }
            }
        } catch (Exception e) {
            throw new SchemaValidationException(
                'Malformed Field_Schema_JSON__c: ' + e.getMessage()
            );
        }
        return result;
    }

    @TestVisible
    private static void clearCache() {
        schemaCache = null;
    }

    /**
     * @description Test-only: inject an in-memory schema without deploying a
     *              Carrier_Credential_Schema__mdt record. Avoids test dependency
     *              on org metadata state.
     */
    @TestVisible
    private static void registerSchemaForTest(CarrierSchema schema) {
        if (schemaCache == null) {
            schemaCache = new Map<String, CarrierSchema>();
        }
        if (schema != null && String.isNotBlank(schema.carrierCode)) {
            schemaCache.put(schema.carrierCode, schema);
        }
    }
}
