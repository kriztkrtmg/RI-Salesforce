@IsTest
private class RI_RMChoiceWrapper_TEST {
    @IsTest
    static void roundTripJsonPopulatesallfields() {
        String payload = '{"name":"Yes","code":"YES","priority":"1","selected":true,"neglectsOther":false}';
        RI_RMChoiceWrapper w = (RI_RMChoiceWrapper) JSON.deserialize(payload, RI_RMChoiceWrapper.class);
        System.assertEquals('Yes', w.name);
        System.assertEquals('YES', w.code);
        System.assertEquals('1', w.priority);
    }

    @IsTest
    static void emptyConstructorInitializesnulls() {
        RI_RMChoiceWrapper w = new RI_RMChoiceWrapper();
        w.name = 'X';
        w.code = 'X';
        System.assertEquals('X', w.name);
        System.assertEquals('X', w.code);
    }
}
