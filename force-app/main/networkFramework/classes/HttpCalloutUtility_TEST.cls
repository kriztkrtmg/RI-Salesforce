@IsTest
public with sharing class HttpCalloutUtility_TEST {

        private static final String NAME = 'test';

        private static final String PATH = '/v1/query';

        private static final String QUERY_STRING = 'param1=value';

        private static final String PAYLOAD = 'payload';

        private static final String ACCEPT = 'Accept';

        private static final String APPLICATION_JSON = 'application/json';

        @IsTest
        static void doGet() {
            Object result;
            HttpCalloutUtilityParams params = new HttpCalloutUtilityParams()
                .setHttpBodyTypeEnum(HttpBodyTypeEnum.STRING_TYPE)
                .setUrlOrNamedCredential(NAME)
                .setHeaderMap(new Map<String, Object>{
                    ACCEPT => APPLICATION_JSON
            });
            Test.setMock(HttpCalloutMock.class, new HttpCalloutGenericMockImpl());
            result = HttpCalloutUtility.doGet(params);
            System.assertNotEquals(null, result);
        }

        @IsTest
        static void doGetWithParams() {
            Object result;
            HttpCalloutUtilityParams params = new HttpCalloutUtilityParams()
                .setHttpBodyTypeEnum(HttpBodyTypeEnum.STRING_TYPE)
                .setUrlOrNamedCredential(NAME)
                .setHeaderMap(new Map<String, Object>{
                    ACCEPT => APPLICATION_JSON
            });
            Test.setMock(HttpCalloutMock.class, new HttpCalloutGenericMockImpl());
            result = HttpCalloutUtility.doGet(NAME, PATH, QUERY_STRING);
            System.assertNotEquals(null, result);
        }

        @IsTest
        static void doPost() {
            Object result;
            HttpCalloutUtilityParams params = new HttpCalloutUtilityParams()
                .setHttpBodyTypeEnum(HttpBodyTypeEnum.STRING_TYPE)
                .setUrlOrNamedCredential(NAME)
                .setHeaderMap(new Map<String, Object>{
                    ACCEPT => APPLICATION_JSON
            });
            params.setPayload(PAYLOAD);
            Test.setMock(HttpCalloutMock.class, new HttpCalloutGenericMockImpl());
            result = HttpCalloutUtility.doPost(params);
            System.assertNotEquals(null, result);
        }

        @IsTest
        static void doPut() {
            Object result;
            HttpCalloutUtilityParams params = new HttpCalloutUtilityParams()
                .setHttpBodyTypeEnum(HttpBodyTypeEnum.STRING_TYPE)
                .setUrlOrNamedCredential(NAME)
                .setHeaderMap(new Map<String, Object>{
                    ACCEPT => APPLICATION_JSON
            });
            params.setPayload(PAYLOAD);
            Test.setMock(HttpCalloutMock.class, new HttpCalloutGenericMockImpl());
            result = HttpCalloutUtility.doPut(params);
            System.assertNotEquals(null, result);
        }

        @IsTest
        static void doPatch() {
            Object result;
            HttpCalloutUtilityParams params = new HttpCalloutUtilityParams()
                .setHttpBodyTypeEnum(HttpBodyTypeEnum.STRING_TYPE)
                .setUrlOrNamedCredential(NAME)
                .setPayload(PAYLOAD);
            Test.setMock(HttpCalloutMock.class, new HttpCalloutGenericMockImpl());
            result = HttpCalloutUtility.doPatch(params);
            System.assertNotEquals(null, result);
        }

        @IsTest
        static void doDelete() {
            Object result;
            HttpCalloutUtilityParams params = new HttpCalloutUtilityParams()
                .setHttpBodyTypeEnum(HttpBodyTypeEnum.STRING_TYPE)
                .setUrlOrNamedCredential(NAME)
                .setPayload(PAYLOAD);
            Test.setMock(HttpCalloutMock.class, new HttpCalloutGenericMockImpl());
            result = HttpCalloutUtility.doDelete(params);
            System.assertNotEquals(null, result);
        }
}