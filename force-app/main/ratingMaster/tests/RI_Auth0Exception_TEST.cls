@IsTest
private class RI_Auth0Exception_TEST {
    @IsTest
    static void canBeThrownAndCaught() {
        try {
            throw new RI_Auth0Exception('boom');
        } catch (RI_Auth0Exception e) {
            System.assertEquals('boom', e.getMessage());
        }
    }
}
