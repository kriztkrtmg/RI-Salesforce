@IsTest
private class RI_CustomExceptions_TEST {
    @IsTest
    static void forbiddenExceptionPreservesMessage() {
        try {
            throw new RI_ForbiddenException('caller lacks RNG_Read_User_Permissions');
        } catch (RI_ForbiddenException e) {
            System.assertEquals('caller lacks RNG_Read_User_Permissions', e.getMessage());
        }
    }

    @IsTest
    static void serviceExceptionPreservesMessage() {
        try {
            throw new RI_ServiceException('downstream timeout');
        } catch (RI_ServiceException e) {
            System.assertEquals('downstream timeout', e.getMessage());
        }
    }

    @IsTest
    static void conflictExceptionPreservesMessage() {
        try {
            throw new RI_ConflictException('duplicate external id');
        } catch (RI_ConflictException e) {
            System.assertEquals('duplicate external id', e.getMessage());
        }
    }

    @IsTest
    static void missingParamExceptionPreservesMessage() {
        try {
            throw new RI_MissingParamException('field is required');
        } catch (RI_MissingParamException e) {
            System.assertEquals('field is required', e.getMessage());
        }
    }
}
