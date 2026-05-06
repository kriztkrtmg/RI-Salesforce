@IsTest
private class RI_ServiceException_TEST {
    @IsTest
    static void canBeThrownAndCaught() {
        try {
            throw new RI_ServiceException('boom');
        } catch (RI_ServiceException e) {
            System.assertEquals('boom', e.getMessage());
        }
    }
}
