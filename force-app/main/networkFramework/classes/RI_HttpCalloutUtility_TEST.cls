@IsTest
public with sharing class RI_HttpCalloutUtility_TEST {

        private static final String NAME = 'test';

        private static final String PATH = '/v1/query';

        private static final String QUERY_STRING = 'param1=value';

        private static final String PAYLOAD = 'payload';

        private static final String ACCEPT = 'Accept';

        private static final String APPLICATION_JSON = 'application/json';

        @IsTest
        static void doGet() {
            Object result;
            RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams()
                .setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE)
                .setUrlOrNamedCredential(NAME)
                .setHeaderMap(new Map<String, Object>{
                    ACCEPT => APPLICATION_JSON
            });
            Test.setMock(HttpCalloutMock.class, new RI_HttpCalloutGenericMockImpl());
            result = RI_HttpCalloutUtility.doGet(params);
            System.assertNotEquals(null, result);
        }

        @IsTest
        static void doGetWithParams() {
            Object result;
            RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams()
                .setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE)
                .setUrlOrNamedCredential(NAME)
                .setHeaderMap(new Map<String, Object>{
                    ACCEPT => APPLICATION_JSON
            });
            Test.setMock(HttpCalloutMock.class, new RI_HttpCalloutGenericMockImpl());
            result = RI_HttpCalloutUtility.doGet(NAME, PATH, QUERY_STRING);
            System.assertNotEquals(null, result);
        }

        @IsTest
        static void doPost() {
            Object result;
            RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams()
                .setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE)
                .setUrlOrNamedCredential(NAME)
                .setHeaderMap(new Map<String, Object>{
                    ACCEPT => APPLICATION_JSON
            });
            params.setPayload(PAYLOAD);
            Test.setMock(HttpCalloutMock.class, new RI_HttpCalloutGenericMockImpl());
            result = RI_HttpCalloutUtility.doPost(params);
            System.assertNotEquals(null, result);
        }

        @IsTest
        static void doPut() {
            Object result;
            RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams()
                .setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE)
                .setUrlOrNamedCredential(NAME)
                .setHeaderMap(new Map<String, Object>{
                    ACCEPT => APPLICATION_JSON
            });
            params.setPayload(PAYLOAD);
            Test.setMock(HttpCalloutMock.class, new RI_HttpCalloutGenericMockImpl());
            result = RI_HttpCalloutUtility.doPut(params);
            System.assertNotEquals(null, result);
        }

        @IsTest
        static void doPatch() {
            Object result;
            RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams()
                .setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE)
                .setUrlOrNamedCredential(NAME)
                .setPayload(PAYLOAD);
            Test.setMock(HttpCalloutMock.class, new RI_HttpCalloutGenericMockImpl());
            result = RI_HttpCalloutUtility.doPatch(params);
            System.assertNotEquals(null, result);
        }

        @IsTest
        static void doDelete() {
            Object result;
            RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams()
                .setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE)
                .setUrlOrNamedCredential(NAME)
                .setPayload(PAYLOAD);
            Test.setMock(HttpCalloutMock.class, new RI_HttpCalloutGenericMockImpl());
            result = RI_HttpCalloutUtility.doDelete(params);
            System.assertNotEquals(null, result);
        }
}