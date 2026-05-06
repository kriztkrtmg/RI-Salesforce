@IsTest
private class RI_Auth0TokenDTO_TEST {
    @IsTest
    static void allFieldsSettable() {
        RI_Auth0TokenDTO d = new RI_Auth0TokenDTO();
        d.accessToken = 'tok';
        d.expiresInSeconds = 3600;
        d.expiresAt = Datetime.now();
        System.assertEquals('tok', d.accessToken);
        System.assertEquals(3600, d.expiresInSeconds);
        System.assertNotEquals(null, d.expiresAt);
    }
}
